# frozen_string_literal: true

module AgentJail
  class Configuration
    VALID_ON_UNSUPPORTED = %i[warn raise ignore].freeze

    attr_accessor :default_timeout, :default_memory_mb, :default_fs_allow, :on_unsupported

    def initialize
      @default_timeout = 30
      @default_memory_mb = 512
      @default_fs_allow = []
      @on_unsupported = :warn
    end

    def validate!
      return if VALID_ON_UNSUPPORTED.include?(@on_unsupported)

      raise ArgumentError,
            "on_unsupported must be one of #{VALID_ON_UNSUPPORTED.inspect}, got #{@on_unsupported.inspect}"
    end
  end
end
