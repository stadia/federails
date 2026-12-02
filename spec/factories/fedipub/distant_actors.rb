FactoryBot.define do
  factory :distant_actor, class: 'Fedipub::Actor' do
    entity { nil }
    actor_type { 'Person' }
    federated_url { "https://example.com/actors/#{rand(1...10_000)}" }
    username { Faker::Internet.username separators: ['-', '_'] }
    server { 'example.com' }
    inbox_url { "#{federated_url}/inbox" }
    outbox_url { "#{federated_url}/outbox" }
    shared_inbox_url { 'https://example.com/inbox' }
    followers_url { "#{federated_url}/followers" }
    followings_url { "#{federated_url}/followings" }
    profile_url { "https://example.com/users/#{federated_url.split('/').last}" }
    local { false }

    trait :with_public_key do
      public_key { OpenSSL::PKey::RSA.new(2048).public_to_pem }
    end
  end
end
