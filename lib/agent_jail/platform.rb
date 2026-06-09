# frozen_string_literal: true

module AgentJail
  module Platform
    def self.linux?
      RUBY_PLATFORM.include?("linux")
    end

    def self.macos?
      RUBY_PLATFORM.include?("darwin")
    end

    def self.windows?
      RUBY_PLATFORM.match?(/mingw|mswin|cygwin/)
    end

    def self.fork_supported?
      linux? || macos?
    end

    def self.landlock_supported?
      return false unless linux?

      kernel_version >= Gem::Version.new("5.13")
    end

    def self.kernel_version
      return Gem::Version.new("0.0") unless linux?

      read_kernel_version
    end

    def self.read_kernel_version
      content = File.read("/proc/version")
      match = content.match(/Linux version (\d+\.\d+)/)
      match ? Gem::Version.new(match[1]) : Gem::Version.new("0.0")
    rescue StandardError
      Gem::Version.new("0.0")
    end
    private_class_method :read_kernel_version
  end
end
