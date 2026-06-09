# frozen_string_literal: true

module AgentJail
  # Orchestrates the fork + pipe + monitor pattern.
  # Forks a child, applies a wall-clock timeout monitor thread, reads the result.
  class Runner
    def initialize(options, &block)
      cfg = AgentJail.configuration
      @timeout     = options.fetch(:timeout, cfg.default_timeout)
      @cpu_timeout = options.fetch(:cpu_timeout, @timeout)
      @memory_mb   = options.fetch(:memory_mb, cfg.default_memory_mb)
      @fs_allow    = options.fetch(:fs_allow, cfg.default_fs_allow)
      @fs_read_allow = options.fetch(:fs_read_allow, [])
      @block = block
    end

    def call
      read, write = IO.pipe

      child_pid = fork do
        read.close
        Child.new(
          write: write,
          cpu_timeout: @cpu_timeout,
          memory_mb: @memory_mb,
          fs_allow: @fs_allow,
          fs_read_allow: @fs_read_allow,
          block: @block
        ).run
        exit!(0)
      end

      write.close
      raw, status = wait_for_child(read, child_pid)
      read.close

      parse_result(raw, status)
    end

    private

    def wait_for_child(read_io, child_pid)
      monitor = Thread.new do
        sleep(@timeout)
        Process.kill(:KILL, child_pid)
      rescue Errno::ESRCH
        # Child already exited before wall-clock timeout — no-op
      end

      raw = read_io.read
      _pid, status = Process.waitpid2(child_pid)
      monitor.kill
      monitor.join

      [raw, status]
    end

    def parse_result(raw, status)
      result = Pipe.read_result(raw)
      return raise_from_result(result) if result

      # Pipe was empty — child was killed before writing
      raise_from_signal(status)
    end

    def raise_from_result(result)
      case result[:status]
      when :ok
        result[:value]
      when :error
        klass = result[:class]
        if filesystem_error?(klass)
          raise FilesystemError, result[:message]
        elsif memory_error?(klass)
          raise MemoryError, result[:message]
        else
          raise SandboxError.new(
            original_class: klass,
            original_message: result[:message],
            original_backtrace: result[:backtrace]
          )
        end
      end
    end

    def raise_from_signal(status)
      raise MemoryError, "Process exceeded #{@memory_mb}MB memory limit" unless status.signaled?

      sig = status.termsig
      case sig
      when Signal.list["XCPU"]
        raise TimeoutError, "Process exceeded #{@cpu_timeout}s CPU time limit"
      when Signal.list["SEGV"]
        raise MemoryError, "Process exceeded #{@memory_mb}MB memory limit (SIGSEGV)"
      else
        # SIGKILL (9) — sent by our monitor thread (wall-clock) or OS OOM killer
        raise TimeoutError, "Process exceeded #{@timeout}s wall-clock timeout"
      end
    end

    def filesystem_error?(klass)
      %w[Errno::EACCES Errno::EPERM AgentJail::FilesystemError].include?(klass)
    end

    def memory_error?(klass)
      %w[NoMemoryError AgentJail::MemoryError].include?(klass)
    end
  end
end
