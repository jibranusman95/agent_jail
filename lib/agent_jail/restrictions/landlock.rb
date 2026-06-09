# frozen_string_literal: true

module AgentJail
  module Restrictions
    # Applies Linux Landlock filesystem restrictions in the child process.
    # Requires kernel 5.13+ and is a no-op on older kernels.
    class Landlock < Base
      # Paths that are implicitly allowed read-only for Ruby to function.
      # These are added automatically regardless of user-specified fs_allow.
      SYSTEM_READ_PATHS = %w[
        /usr
        /lib
        /lib64
        /proc
        /dev
        /etc
        /run/systemd
      ].freeze

      def initialize(fs_allow:, fs_read_allow:)
        super()
        @fs_allow      = Array(fs_allow)
        @fs_read_allow = Array(fs_read_allow)
      end

      def apply
        ruleset_fd = FFI::Landlock.create_ruleset(FFI::Landlock::ALL_ACCESS_FS)
        raise "landlock_create_ruleset failed: #{ruleset_fd}" if ruleset_fd.negative?

        add_read_only_paths(ruleset_fd)
        add_read_write_paths(ruleset_fd)

        FFI::Landlock.restrict_self(ruleset_fd)
      end

      private

      def add_read_only_paths(ruleset_fd)
        (SYSTEM_READ_PATHS + @fs_read_allow).each do |path|
          add_rule(ruleset_fd, path, FFI::Landlock::ACCESS_FS_READ_ONLY)
        end
      end

      def add_read_write_paths(ruleset_fd)
        @fs_allow.each do |path|
          add_rule(ruleset_fd, path, FFI::Landlock::ACCESS_FS_READ_WRITE)
        end
      end

      def add_rule(ruleset_fd, path, access_mask)
        return unless File.exist?(path)

        File.open(path) do |f|
          result = FFI::Landlock.add_path_rule(ruleset_fd, f.fileno, access_mask)
          # Negative return means the syscall failed; we ignore ENOENT/ENOTDIR silently
          result
        end
      rescue Errno::ENOENT, Errno::ENOTDIR, Errno::EACCES
        # Path doesn't exist or can't be opened — skip it
        nil
      end
    end
  end
end
