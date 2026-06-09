# frozen_string_literal: true

require "ffi"

module AgentJail
  module FFI
    module Setrlimit
      extend ::FFI::Library

      ffi_lib ::FFI::Library::LIBC

      # rlim_t is uint64 on 64-bit platforms
      class RLimit < ::FFI::Struct
        layout :rlim_cur, :uint64,
               :rlim_max, :uint64
      end

      # int setrlimit(int resource, const struct rlimit *rlim)
      attach_function :setrlimit, %i[int pointer], :int

      # POSIX resource limit constants
      RLIMIT_CPU = 0 # CPU time in seconds
      # RLIMIT_AS is virtual address space (address space = memory limit)
      # Linux: 9, macOS: 5
      RLIMIT_AS_LINUX = 9
      RLIMIT_AS_MACOS = 5

      def self.rlimit_as
        RUBY_PLATFORM.include?("darwin") ? RLIMIT_AS_MACOS : RLIMIT_AS_LINUX
      end

      def self.set_memory(bytes)
        rlimit = RLimit.new
        rlimit[:rlim_cur] = bytes
        rlimit[:rlim_max] = bytes
        setrlimit(rlimit_as, rlimit)
      end

      def self.set_cpu(seconds)
        rlimit = RLimit.new
        rlimit[:rlim_cur] = seconds
        rlimit[:rlim_max] = seconds
        setrlimit(RLIMIT_CPU, rlimit)
      end
    end
  end
end
