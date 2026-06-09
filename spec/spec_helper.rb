# frozen_string_literal: true

require "simplecov"
SimpleCov.start do
  add_filter "/spec/"
  # Platform-guarded code (Landlock, Seatbelt, Windows no-op) will not all run
  # on any single platform. 85% is the floor to avoid penalizing correct coverage
  # of multi-platform code that is inherently partially covered per CI run.
  minimum_coverage 85
end

require "agent_jail"

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.disable_monkey_patching!
  config.warnings = false
  config.order = :random
  Kernel.srand config.seed

  config.around do |example|
    AgentJail.reset!
    example.run
    AgentJail.reset!
  end
end
