# frozen_string_literal: true

module PlatformHelpers
  def linux?
    RUBY_PLATFORM.include?("linux")
  end

  def macos?
    RUBY_PLATFORM.include?("darwin")
  end

  def landlock_supported?
    linux? && AgentJail::Platform.kernel_version >= Gem::Version.new("5.13")
  end

  def fork_supported?
    linux? || macos?
  end
end

RSpec.configure do |config|
  config.include PlatformHelpers
end
