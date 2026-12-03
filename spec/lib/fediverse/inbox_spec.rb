require 'rails_helper'
require 'fediverse/inbox'
require 'fediverse/request'

module Fediverse
  RSpec.describe Inbox do
    let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
    let(:distant_actor) { FactoryBot.create :distant_actor }

    describe 'registered handlers' do
      let(:handlers) { described_class.class_variable_get :@@handlers }

      it 'registered a handler for all "Follow" activities' do
        expect(handlers['Follow']['*'].keys).to include Fedipub::ActivityHandlers::FollowHandler
      end

      it 'registered a handler for "Accept" activities on "Follow" object' do
        expect(handlers['Accept']['Follow'].keys).to include Fedipub::ActivityHandlers::AcceptFollowHandler
      end

      it 'registered a handler for "Undo" activities on "Follow" object' do
        expect(handlers['Undo']['Follow'].keys).to include Fedipub::ActivityHandlers::UndoFollowHandler
      end

      it 'registered a handler for "Delete" activities on all activities' do
        expect(handlers['Delete']['*'].keys).to include Fedipub::ActivityHandlers::DeleteHandler
      end

      it 'registered a handler for "Undo" activities on "Delete" activities' do
        expect(handlers['Undo']['Delete'].keys).to include Fedipub::ActivityHandlers::UndoDeleteHandler
      end
    end

    context 'when dispatching incoming activities to a specific actor inbox' do
      let(:payload) do
        {
          'id'     => 'https://allowed.com/abc1234',
          'actor'  => distant_actor.federated_url,
          'to'     => [local_actor.federated_url],
          'type'   => 'Follow',
          'object' => local_actor.federated_url,
        }
      end

      before do
        allow(Fediverse::Request).to receive(:dereference).with(local_actor.federated_url).and_return({ 'id' => local_actor.federated_url, 'type' => 'Person' })
      end

      it 'dispatches activities' do
        allow(Fedipub::ActivityHandlers::FollowHandler).to receive(:perform)
        described_class.dispatch_request(payload, actor_id: local_actor.id)
        expect(Fedipub::ActivityHandlers::FollowHandler).to have_received(:perform).once
      end

      it 'does not dispatch activities coming from blocked users' do
        allow(Fedipub::ActivityHandlers::FollowHandler).to receive(:perform)
        local_actor.block! distant_actor
        described_class.dispatch_request(payload, actor_id: local_actor.id)
        expect(Fedipub::ActivityHandlers::FollowHandler).not_to have_received(:perform)
      end
    end
  end
end
