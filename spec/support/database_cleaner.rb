RSpec.configure do |config|
  config.after do
    DatabaseCleaner.clean_with(:truncation)
  end
end
