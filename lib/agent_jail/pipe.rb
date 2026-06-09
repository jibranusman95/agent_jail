# frozen_string_literal: true

module AgentJail
  # Handles the result pipe protocol between parent and child processes.
  # The child writes exactly one Marshal payload (success or error).
  # The parent reads until EOF and parses it.
  module Pipe
    def self.write_result(io, value)
      io.write(Marshal.dump({ status: :ok, value: value }))
    end

    def self.write_error(io, exception)
      io.write(Marshal.dump({
                              status: :error,
                              class: exception.class.name,
                              message: exception.message,
                              backtrace: exception.backtrace
                            }))
    end

    def self.read_result(raw)
      return nil if raw.nil? || raw.empty?

      Marshal.load(raw)
    end
  end
end
