# frozen_string_literal: true

module AgentJail
  # Base error for all agent_jail exceptions.
  class Error < StandardError; end

  # Raised when the sandboxed block exceeds the wall-clock or CPU time limit.
  class TimeoutError < Error; end

  # Raised when the sandboxed block exceeds the memory (address space) limit.
  class MemoryError < Error; end

  # Raised when the sandboxed block attempts to access a path not in fs_allow.
  class FilesystemError < Error; end

  # Raised when on_unsupported: :raise and the current platform cannot sandbox.
  class UnsupportedPlatformError < Error; end

  # Raised when the sandboxed block raises an exception.
  # Wraps the original exception without requiring the original class to be present.
  class SandboxError < Error
    attr_reader :original_class, :original_message, :original_backtrace

    def initialize(original_class:, original_message:, original_backtrace:)
      @original_class = original_class
      @original_message = original_message
      @original_backtrace = original_backtrace
      super("#{original_class}: #{original_message}")
    end
  end
end
