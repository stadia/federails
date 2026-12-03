require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::FollowHandler do
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  context 'with a valid incoming Follow activity' do
    let(:distant_following) do
      {
        'id'     => 'http://example.com/fake_following_request',
        'actor'  => distant_actor.federated_url,
        'object' => local_actor.federated_url,
      }
    end

    it 'creates the following' do
      expect do
        described_class.send(:perform, distant_following)
      end.to change(Fedipub::Following, :count).by 1
    end

    it 'does not allow following by blocked actors' do
      local_actor.block! distant_actor
      expect do
        described_class.send(:perform, distant_following)
      end.not_to change(Fedipub::Following, :count)
    end
  end
end
