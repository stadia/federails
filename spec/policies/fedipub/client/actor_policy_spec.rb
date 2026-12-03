require 'rails_helper'
require 'pundit/rspec'

RSpec.describe Fedipub::Client::ActorPolicy, type: :policy do
  let(:signed_in_user) { FactoryBot.create :user }
  let(:other_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:scope) { Fedipub::Client::ActorPolicy::Scope.new(nil, Fedipub::Actor).resolve }

  permissions '.scope' do
    it 'returns all the actors' do
      local_actors = FactoryBot.create_list(:user, 2).map(&:fedipub_actor)
      distant_actor = FactoryBot.create :distant_actor

      expect(scope.all).to contain_exactly(*local_actors, distant_actor)
    end
  end

  permissions :index? do
    let(:policy_subject) { Fedipub::Actor }

    it_behaves_like 'an action for everyone'
  end

  permissions :show? do
    let(:policy_subject) { other_actor }

    it_behaves_like 'an action for everyone'
  end
end
