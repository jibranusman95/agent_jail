# frozen_string_literal: true

module AgentJail
  module Restrictions
    # Applies POSIX resource limits (setrlimit) in the child process.
    # Sets both address space (RLIMIT_AS) and CPU time (RLIMIT_CPU).
    class ResourceLimits < Base
      def initialize(memory_mb:, cpu_timeout:)
        super()
        @memory_bytes = memory_mb * 1024 * 1024
        @cpu_timeout  = cpu_timeout
      end

      def apply
        AgentJail::FFI::Setrlimit.set_memory(@memory_bytes)
        AgentJail::FFI::Setrlimit.set_cpu(@cpu_timeout)
      end
    end
  end
end
