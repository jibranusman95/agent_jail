# frozen_string_literal: true

module AgentJail
  # Runs inside the forked child process.
  # Applies restrictions then executes the block, writing the result to the pipe.
  class Child
    def initialize(write:, cpu_timeout:, memory_mb:, fs_allow:, fs_read_allow:, block:)
      @write        = write
      @cpu_timeout  = cpu_timeout
      @memory_mb    = memory_mb
      @fs_allow     = fs_allow
      @fs_read_allow = fs_read_allow
      @block = block
    end

    def run
      apply_restrictions

      begin
        result = @block.call
        Pipe.write_result(@write, result)
      rescue Exception => e
        Pipe.write_error(@write, e)
      ensure
        @write.close
      end
    end

    private

    def apply_restrictions
      # Apply CPU limit first to prevent runaway setup code.
      # Apply filesystem restrictions before the memory (RLIMIT_AS) limit,
      # because Landlock setup allocates memory for FFI structs and file descriptors.
      # Setting RLIMIT_AS too early can cause the setup itself to OOM.
      AgentJail::FFI::Setrlimit.set_cpu(@cpu_timeout)
      apply_filesystem_restrictions
      AgentJail::FFI::Setrlimit.set_memory(@memory_mb * 1024 * 1024)
    end

    def apply_filesystem_restrictions
      if Platform.landlock_supported?
        Restrictions::Landlock.new(
          fs_allow: @fs_allow,
          fs_read_allow: @fs_read_allow
        ).apply
      elsif Platform.macos?
        Restrictions::Seatbelt.new(
          fs_allow: @fs_allow,
          fs_read_allow: @fs_read_allow
        ).apply
      end
    end
  end
end
