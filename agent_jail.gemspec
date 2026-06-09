# frozen_string_literal: true

require_relative "lib/agent_jail/version"

Gem::Specification.new do |spec|
  spec.name = "agent_jail"
  spec.version = AgentJail::VERSION
  spec.authors = ["Jibran Usman"]
  spec.email = ["jibran.usman@eunasolutions.com"]

  spec.summary = "Sandbox LLM tool calls in a child process: timeout, memory, and filesystem limits."
  spec.description = <<~DESC.strip
    Forks a child process, applies Linux Landlock filesystem restrictions and POSIX resource limits
    (setrlimit), then runs your block. If the block times out, exceeds memory, or touches a disallowed
    path, the child is killed and the parent gets a typed exception. macOS uses Seatbelt (sandbox_init).
    Degrades gracefully on unsupported platforms.
  DESC
  spec.homepage = "https://github.com/jibranusman95/agent_jail"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = spec.homepage
  spec.metadata["changelog_uri"] = "#{spec.homepage}/blob/main/CHANGELOG.md"
  spec.metadata["rubygems_mfa_required"] = "true"

  gemspec = File.basename(__FILE__)
  spec.files = IO.popen(%w[git ls-files -z], chdir: __dir__, err: IO::NULL) do |ls|
    ls.readlines("\x0", chomp: true).reject do |f|
      (f == gemspec) ||
        f.start_with?(*%w[bin/ test/ spec/ features/ .git appveyor Gemfile])
    end
  end
  spec.bindir = "exe"
  spec.executables = spec.files.grep(%r{\Aexe/}) { |f| File.basename(f) }
  spec.require_paths = ["lib"]

  spec.add_dependency "ffi", "~> 1.0"
end
