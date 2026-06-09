# frozen_string_literal: true

module AgentJail
  module Restrictions
    # Applies macOS Seatbelt (sandbox_init) filesystem restrictions in the child process.
    class Seatbelt < Base
      SYSTEM_READ_PATHS = %w[
        /usr
        /Library
        /System
        /private/var/db/dyld
        /private/etc
        /dev
        /proc
      ].freeze

      def initialize(fs_allow:, fs_read_allow:)
        super()
        @fs_allow      = Array(fs_allow)
        @fs_read_allow = Array(fs_read_allow)
      end

      def apply
        return unless FFI::Seatbelt::AVAILABLE

        profile = build_profile
        errorbuf_ptr = ::FFI::MemoryPointer.new(:pointer)
        result = FFI::Seatbelt.sandbox_init(profile, 0, errorbuf_ptr)

        return unless result != 0

        err_ptr = errorbuf_ptr.read_pointer
        message = err_ptr.null? ? "sandbox_init failed" : err_ptr.read_string
        FFI::Seatbelt.sandbox_free_error(err_ptr) unless err_ptr.null?
        raise "sandbox_init failed: #{message}"
      end

      private

      def build_profile
        lines = ["(version 1)", "(deny default)"]

        SYSTEM_READ_PATHS.each do |path|
          lines << "(allow file-read* (subpath \"#{path}\"))"
        end

        @fs_read_allow.each do |path|
          lines << "(allow file-read* (subpath \"#{path}\"))"
        end

        @fs_allow.each do |path|
          lines << "(allow file-read-write* (subpath \"#{path}\"))"
        end

        lines << "(allow process-exec*)"
        lines << "(allow mach*)"
        lines << "(allow sysctl*)"
        lines << "(allow signal)"
        lines << "(allow network* (local))"

        lines.join("\n")
      end
    end
  end
end
