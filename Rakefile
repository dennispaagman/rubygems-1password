# frozen_string_literal: true

require "bundler/gem_tasks"
require "rake/testtask"

Rake::TestTask.new(:test) do |t|
  t.libs << "test"
  t.test_files = FileList["test/test_*.rb"]
end

begin
  require "rubocop/rake_task"
  RuboCop::RakeTask.new
rescue LoadError
  nil
end

task default: %i[test rubocop]

desc "Run mutation tests"
task :mutation do
  sources = FileList["lib/rubygems/credential_store/one_password/*.rb"].exclude(/version/)
  sh "bundle exec mutineer run #{sources.join(" ")}"
end
