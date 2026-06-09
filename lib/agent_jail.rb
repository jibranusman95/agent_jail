# frozen_string_literal: true

require "agent_jail/version"
require "agent_jail/configuration"
require "agent_jail/errors"
require "agent_jail/platform"
require "agent_jail/pipe"
require "agent_jail/ffi/setrlimit"
require "agent_jail/restrictions/base"
require "agent_jail/restrictions/resource_limits"
require "agent_jail/child"
require "agent_jail/runner"

if AgentJail::Platform.linux?
  require "agent_jail/ffi/landlock"
  require "agent_jail/restrictions/landlock"
end

# Seatbelt files load on all platforms — ffi/seatbelt.rb sets AVAILABLE = false
# when libsandbox is not present, and Restrictions::Seatbelt#apply is a no-op then.
require "agent_jail/ffi/seatbelt"
require "agent_jail/restrictions/seatbelt"

module AgentJail
  class << self
    def configure
      yield configuration
      configuration.validate!
    end

    def configuration
      @configuration ||= Configuration.new
    end

    def reset!
      @configuration = nil
    end

    # Run a block inside a sandboxed child process with resource limits and
    # optional filesystem restrictions.
    #
    # @param timeout [Integer] wall-clock timeout in seconds (default: 30)
    # @param cpu_timeout [Integer] CPU time limit in seconds (default: same as timeout)
    # @param memory_mb [Integer] address space limit in MB (default: 512)
    # @param fs_allow [Array<String>] read-write paths the child may access
    # @param fs_read_allow [Array<String>] read-only paths the child may access
    # @return the block's return value
    def run(**options, &block)
      raise ArgumentError, "block required" unless block

      unless Platform.fork_supported?
        handle_unsupported("Sandboxing is not supported on #{RUBY_PLATFORM}")
        return block.call
      end

      Runner.new(options, &block).call
    end

    private

    def handle_unsupported(reason)
      case configuration.on_unsupported
      when :raise
        raise UnsupportedPlatformError, reason
      when :warn
        warn "[AgentJail] WARNING: #{reason}. Running block unsandboxed."
      when :ignore
        nil
      end
    end
  end
end
