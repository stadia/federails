RSpec.configure do |config|
  config.after do
    DatabaseCleaner.clean_with(:truncation)
  end

  # `user_known` is created once in before(:suite) and committed, so it must not outlive the run
  config.after(:suite) do
    DatabaseCleaner.clean_with(:truncation)
  end
end
