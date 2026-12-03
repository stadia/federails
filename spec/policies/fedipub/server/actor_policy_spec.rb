require 'rails_helper'

RSpec.describe Fedipub::Server::ActorPolicy, type: :policy do
  let(:signed_in_user) { FactoryBot.create :user }
  let(:scope) { Fedipub::Server::ActorPolicy::Scope.new(nil, Fedipub::Actor).resolve }

  permissions '.scope' do
    it 'returns all the actors' do
      actors = FactoryBot.create_list(:user, 2).map(&:fedipub_actor)

      expect(scope).to match_array(actors)
    end
  end

  permissions :show? do
    let(:policy_subject) { signed_in_user.fedipub_actor }

    it_behaves_like 'an action for everyone'
  end
end
