# frozen_string_literal: true

require "ffi"

module AgentJail
  module FFI
    # FFI bindings for the Linux Landlock LSM (kernel 5.13+).
    # Uses raw syscalls via libc's syscall(2) since Landlock has no libc wrappers.
    module Landlock
      extend ::FFI::Library

      ffi_lib ::FFI::Library::LIBC

      # Landlock ABI v1 filesystem access rights
      ACCESS_FS_EXECUTE    = 1 << 0
      ACCESS_FS_WRITE_FILE = 1 << 1
      ACCESS_FS_READ_FILE  = 1 << 2
      ACCESS_FS_READ_DIR   = 1 << 3
      ACCESS_FS_REMOVE_DIR = 1 << 4
      ACCESS_FS_REMOVE_FILE = 1 << 5
      ACCESS_FS_MAKE_CHAR  = 1 << 6
      ACCESS_FS_MAKE_DIR   = 1 << 7
      ACCESS_FS_MAKE_REG   = 1 << 8
      ACCESS_FS_MAKE_SOCK  = 1 << 9
      ACCESS_FS_MAKE_FIFO  = 1 << 10
      ACCESS_FS_MAKE_BLOCK = 1 << 11
      ACCESS_FS_MAKE_SYM   = 1 << 12

      # Composite access groups
      ACCESS_FS_READ_WRITE = ACCESS_FS_READ_FILE | ACCESS_FS_READ_DIR |
                             ACCESS_FS_WRITE_FILE | ACCESS_FS_REMOVE_FILE |
                             ACCESS_FS_MAKE_REG | ACCESS_FS_MAKE_DIR
      ACCESS_FS_READ_ONLY  = ACCESS_FS_READ_FILE | ACCESS_FS_READ_DIR

      # All ABI v1 access bits — used in ruleset's handled_access_fs
      ALL_ACCESS_FS = ACCESS_FS_EXECUTE | ACCESS_FS_WRITE_FILE | ACCESS_FS_READ_FILE |
                      ACCESS_FS_READ_DIR | ACCESS_FS_REMOVE_DIR | ACCESS_FS_REMOVE_FILE |
                      ACCESS_FS_MAKE_CHAR | ACCESS_FS_MAKE_DIR | ACCESS_FS_MAKE_REG |
                      ACCESS_FS_MAKE_SOCK | ACCESS_FS_MAKE_FIFO | ACCESS_FS_MAKE_BLOCK |
                      ACCESS_FS_MAKE_SYM

      RULE_PATH_BENEATH = 1

      # Syscall numbers (x86_64 Linux)
      SYS_LANDLOCK_CREATE_RULESET = 444
      SYS_LANDLOCK_ADD_RULE       = 445
      SYS_LANDLOCK_RESTRICT_SELF  = 446

      # prctl option
      PR_SET_NO_NEW_PRIVS = 38

      # struct landlock_ruleset_attr { __u64 handled_access_fs; }
      class RulesetAttr < ::FFI::Struct
        layout :handled_access_fs, :uint64
      end

      # struct landlock_path_beneath_attr — packed (no padding between fields)
      # __u64 allowed_access; __s32 parent_fd;
      class PathBeneathAttr < ::FFI::Struct
        pack 1
        layout :allowed_access, :uint64,
               :parent_fd, :int32
      end

      # syscall(number, ...) — varargs, each extra arg is a (type, value) pair
      attach_function :syscall, %i[long varargs], :long
      attach_function :prctl, %i[int ulong ulong ulong ulong], :int
      attach_function :close, [:int], :int

      def self.create_ruleset(handled_access_fs)
        attr = RulesetAttr.new
        attr[:handled_access_fs] = handled_access_fs
        syscall(SYS_LANDLOCK_CREATE_RULESET, :pointer, attr.to_ptr, :size_t, attr.size, :uint32, 0)
      end

      def self.add_path_rule(ruleset_fd, path_fd, allowed_access)
        attr = PathBeneathAttr.new
        attr[:allowed_access] = allowed_access
        attr[:parent_fd] = path_fd
        syscall(SYS_LANDLOCK_ADD_RULE,
                :int, ruleset_fd,
                :uint32, RULE_PATH_BENEATH,
                :pointer, attr.to_ptr,
                :uint32, 0)
      end

      def self.restrict_self(ruleset_fd)
        prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0)
        result = syscall(SYS_LANDLOCK_RESTRICT_SELF, :int, ruleset_fd, :uint32, 0)
        close(ruleset_fd)
        result
      end
    end
  end
end
