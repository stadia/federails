FactoryBot.define do
  factory :block, class: 'Fedipub::Block' do
    actor factory: [:local_actor]
    blocked_actor factory: [:distant_actor]
  end
end
