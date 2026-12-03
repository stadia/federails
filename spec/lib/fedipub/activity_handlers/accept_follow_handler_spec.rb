require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::AcceptFollowHandler do
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  context 'with a valid incoming Accept/Follow activity' do
    let(:local_following) { Fedipub::Following.create actor: local_actor, target_actor: distant_actor }
    let(:payload) do
      {
        'actor' => distant_actor.federated_url,
      }
    end
    let(:following) do
      {
        'type'   => 'Follow',
        'actor'  => local_following.actor.federated_url,
        'object' => local_following.target_actor.federated_url,
      }
    end

    it 'accepts the following request' do
      allow(Fediverse::Request).to receive(:dereference).and_return following
      described_class.send(:perform, payload)

      local_following.reload
      expect(local_following).to be_accepted
    end
  end

  describe '.perform' do
    let(:local_following) { Fedipub::Following.create(actor: local_actor, target_actor: distant_actor) }
    let(:payload) do
      {
        'actor' => distant_actor.federated_url,
      }
    end
    let(:following) do
      {
        'type'   => 'Follow',
        'actor'  => local_following.actor.federated_url,
        'object' => local_following.target_actor.federated_url,
      }
    end

    it 'accepts the following request' do
      allow(Fediverse::Request).to receive(:dereference).and_return(following)
      described_class.perform(payload)

      local_following.reload
      expect(local_following).to be_accepted
    end

    it 'returns without raising when no matching following exists' do
      non_existent_payload = {
        'actor'  => distant_actor.federated_url,
        'object' => 'https://remote.example/activities/non-existent-follow',
      }
      following_data = {
        'type'   => 'Follow',
        'actor'  => local_actor.federated_url,
        'object' => distant_actor.federated_url,
      }
      allow(Fediverse::Request).to receive(:dereference).and_return(following_data)

      expect { described_class.perform(non_existent_payload) }.not_to raise_error
    end

    it 'returns without raising when the original follow activity cannot be dereferenced' do
      allow(Fediverse::Request).to receive(:dereference).and_return(nil)

      expect { described_class.perform(payload.merge('object' => 'https://remote.example/missing')) }.not_to raise_error
    end
  end
end
