require 'rails_helper'

RSpec.describe Fedipub::ActivityHandlers::UndoFollowHandler do
  let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
  let(:distant_actor) { FactoryBot.create :distant_actor }

  context 'with a valid incoming Undo/Follow activity' do
    let(:payload) do
      {
        'object' => following,
      }
    end
    let(:following) do
      {
        'type'   => 'Follow',
        'actor'  => local_following.actor.federated_url,
        'object' => local_following.target_actor.federated_url,
      }
    end

    before do
      allow(Fediverse::Request).to receive(:get).and_return following
    end

    context 'with a pending following' do
      let(:local_following) { Fedipub::Following.create actor: local_actor, target_actor: distant_actor }

      it 'destroys the target Following' do
        expect do
          described_class.send(:perform, payload)
        end.to change(Fedipub::Following, :count).by(-1)
      end
    end

    context 'with an accepted following' do
      let(:local_following) { Fedipub::Following.create actor: local_actor, target_actor: distant_actor, status: :accepted }

      it 'destroys the target Following' do
        expect do
          described_class.send(:perform, payload)
        end.to change(Fedipub::Following, :count).by(-1)
      end
    end
  end

  describe '.perform' do
    let(:payload) do
      {
        'object' => following,
      }
    end
    let(:following) do
      {
        'type'   => 'Follow',
        'actor'  => local_following.actor.federated_url,
        'object' => local_following.target_actor.federated_url,
      }
    end

    before do
      allow(Fediverse::Request).to receive(:get).and_return(following)
    end

    context 'with a pending following' do
      let(:local_following) { Fedipub::Following.create(actor: local_actor, target_actor: distant_actor) }

      it 'destroys the target Following' do
        expect do
          described_class.perform(payload)
        end.to change(Fedipub::Following, :count).by(-1)
      end
    end

    context 'with an accepted following' do
      let(:local_following) { Fedipub::Following.create(actor: local_actor, target_actor: distant_actor, status: :accepted) }

      it 'destroys the target Following' do
        expect do
          described_class.perform(payload)
        end.to change(Fedipub::Following, :count).by(-1)
      end
    end

    context 'when object is a follow URL string' do
      let(:payload) do
        {
          'object' => 'https://remote.example/activities/follow-undo',
        }
      end
      let(:local_following) { Fedipub::Following.create(actor: local_actor, target_actor: distant_actor) }

      before do
        allow(Fediverse::Request).to receive(:dereference).with(payload['object']).and_return(following)
      end

      it 'dereferences the original activity before destroying the following' do
        expect do
          described_class.perform(payload)
        end.to change(Fedipub::Following, :count).by(-1)
      end
    end
  end
end
