require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::RejectFollowHandler do
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  describe '.perform' do
    let!(:pending_following) { Fedipub::Following.create(actor: local_actor, target_actor: distant_actor) }
    let(:payload) do
      {
        'actor'  => distant_actor.federated_url,
        'object' => 'https://example.com/follows/1',
      }
    end
    let(:follow_object) do
      {
        'type'   => 'Follow',
        'actor'  => pending_following.actor.federated_url,
        'object' => pending_following.target_actor.federated_url,
      }
    end

    before do
      allow(Fediverse::Request).to receive(:dereference).with(payload['object']).and_return(follow_object)
    end

    it 'destroys the pending following' do
      expect do
        described_class.perform(payload)
      end.to change(Fedipub::Following, :count).by(-1)
    end

    it 'does not raise when no matching following exists' do
      pending_following.destroy

      expect do
        described_class.perform(payload)
      end.not_to raise_error
    end

    it 'returns without raising when the original follow activity cannot be dereferenced' do
      allow(Fediverse::Request).to receive(:dereference).with(payload['object']).and_return(nil)

      expect { described_class.perform(payload) }.not_to raise_error
    end

    it 'does not destroy an accepted following' do
      pending_following.update!(status: :accepted)

      expect do
        described_class.perform(payload)
      end.not_to change(Fedipub::Following, :count)

      expect(pending_following.reload).to be_accepted
    end

    context 'when the activity actor is not the target of the follow' do
      let(:other_actor) { FactoryBot.create :distant_actor }
      let(:payload) do
        {
          'actor'  => other_actor.federated_url,
          'object' => 'https://example.com/follows/1',
        }
      end

      it 'raises an error' do
        expect do
          described_class.perform(payload)
        end.to raise_error('Follow not rejected by target actor but by someone else')
      end
    end
  end
end
