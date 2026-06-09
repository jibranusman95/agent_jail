# frozen_string_literal: true

module AgentJail
  module Restrictions
    # Base interface for all restriction strategies.
    # Each subclass implements #apply which is called in the child process
    # before the sandboxed block runs.
    class Base
      def apply
        raise NotImplementedError, "#{self.class}#apply not implemented"
      end
    end
  end
end
