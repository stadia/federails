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
        expect(handlers['Follow']['*'].keys).to include(Fedipub::ActivityHandlers::FollowHandler)
      end

      it 'registered a handler for "Accept" activities on "Follow" object' do
        expect(handlers['Accept']['Follow'].keys).to include(Fedipub::ActivityHandlers::AcceptFollowHandler)
      end

      it 'registered a handler for "Reject" activities on "Follow" object' do
        expect(handlers['Reject']['Follow'].keys).to include(Fedipub::ActivityHandlers::RejectFollowHandler)
      end

      it 'registered a handler for "Undo" activities on "Follow" object' do
        expect(handlers['Undo']['Follow'].keys).to include(Fedipub::ActivityHandlers::UndoFollowHandler)
      end

      it 'registered a handler for "Delete" activities on all activities' do
        expect(handlers['Delete']['*'].keys).to include(Fedipub::ActivityHandlers::DeleteHandler)
      end

      it 'registered a handler for "Undo" activities on "Delete" activities' do
        expect(handlers['Undo']['Delete'].keys).to include(Fedipub::ActivityHandlers::UndoDeleteHandler)
      end

      it 'registers a built-in handler for Like activities' do
        expect(handlers['Like']['*'].keys).to include(Fedipub::ActivityHandlers::LikeHandler)
      end

      it 'registers a built-in handler for Undo Like activities' do
        expect(handlers['Undo']['Like'].keys).to include(Fedipub::ActivityHandlers::UndoLikeHandler)
      end

      it 'registers a built-in handler for Announce activities' do
        expect(handlers['Announce']['*'].keys).to include(Fedipub::ActivityHandlers::AnnounceHandler)
      end

      it 'registers a built-in handler for Undo Announce activities' do
        expect(handlers['Undo']['Announce'].keys).to include(Fedipub::ActivityHandlers::UndoAnnounceHandler)
      end

      it 'registers a built-in handler for Block activities' do
        expect(handlers['Block']['*'].keys).to include(Fedipub::ActivityHandlers::BlockHandler)
      end

      it 'registers a built-in handler for Undo Block activities' do
        expect(handlers['Undo']['Block'].keys).to include(Fedipub::ActivityHandlers::UndoBlockHandler)
      end
    end

    describe '.dispatch_request' do
      let(:payload) do
        {
          'id'     => 'http://example.com/activities/1',
          'type'   => 'Follow',
          'actor'  => local_actor.federated_url,
          'object' => distant_actor.federated_url,
        }
      end

      before do
        allow(Fediverse::Request).to receive(:dereference) { |url| { 'id' => url, 'type' => 'Person' } }
      end

      context 'when the activity has not been seen before' do
        it 'processes the activity' do
          expect { described_class.dispatch_request(payload) }.to change(Fedipub::Following, :count).by(1)
        end

        it 'records the federated_url on the created activity' do
          described_class.dispatch_request(payload)
          expect(Fedipub::Activity.find_by(federated_url: 'http://example.com/activities/1')).to be_present
        end
      end

      context 'when the activity has already been processed' do
        before do
          described_class.dispatch_request(payload)
        end

        it 'returns :duplicate' do
          expect(described_class.dispatch_request(payload)).to eq(:duplicate)
        end

        it 'does not process the activity again' do
          expect { described_class.dispatch_request(payload) }.not_to change(Fedipub::Following, :count)
        end
      end

      context 'when a Delete activity has already been processed' do
        let!(:distant_actor_for_delete) { FactoryBot.create :distant_actor }
        let(:delete_payload) do
          {
            'id'     => 'http://example.com/activities/delete_1',
            'type'   => 'Delete',
            'actor'  => distant_actor_for_delete.federated_url,
            'object' => distant_actor_for_delete.federated_url,
          }
        end

        before do
          allow(Fedipub::Utils::Actor).to receive(:tombstone!)
          described_class.dispatch_request(delete_payload)
        end

        it 'returns :duplicate for the same Delete activity' do
          expect(described_class.dispatch_request(delete_payload)).to eq(:duplicate)
        end

        it 'records the delete federated_url on a stored activity' do
          activity = Fedipub::Activity.find_by(federated_url: delete_payload['id'])
          expect(activity).to be_present
          expect(activity.action).to eq('Delete')
        end
      end

      context 'when receiving an Update with no actor' do
        let(:payload) do
          {
            'id'     => 'https://evil.com/activities/3',
            'type'   => 'Update',
            'object' => {
              'id'      => 'https://example.com/posts/1',
              'type'    => 'Note',
              'content' => 'hacked content',
            },
          }
        end

        it 'rejects the update' do
          expect(described_class.dispatch_request(payload)).to be(false)
        end
      end

      context 'when receiving an unauthorized Update activity' do
        let(:payload) do
          {
            'id'     => 'https://evil.com/activities/1',
            'type'   => 'Update',
            'actor'  => 'https://evil.com/users/attacker',
            'object' => {
              'id'      => 'https://example.com/posts/1',
              'type'    => 'Note',
              'content' => 'hacked content',
            },
          }
        end

        it 'rejects the update' do
          expect(described_class.dispatch_request(payload)).to be(false)
        end
      end

      context 'when receiving an Update with missing object id but actor present' do
        let(:payload) do
          {
            'id'     => 'https://evil.com/activities/2',
            'type'   => 'Update',
            'actor'  => 'https://evil.com/users/attacker',
            'object' => {
              'type'    => 'Note',
              'content' => 'hacked content',
            },
          }
        end

        it 'rejects the update' do
          expect(described_class.dispatch_request(payload)).to be(false)
        end
      end

      context 'when receiving an Update with matching origin but no handler' do
        let(:payload) do
          {
            'id'     => 'https://example.com/activities/1',
            'type'   => 'Update',
            'actor'  => 'https://example.com/users/author',
            'object' => {
              'id'      => 'https://example.com/posts/1',
              'type'    => 'Note',
              'content' => 'updated content',
            },
          }
        end

        before do
          allow(described_class).to receive(:get_handlers).and_return({})
        end

        it 'falls through as unhandled instead of being rejected by origin check' do
          expect(described_class.dispatch_request(payload)).to be(false)
        end
      end

      context 'when the payload has no id' do
        let(:payload) do
          {
            'type'   => 'Follow',
            'actor'  => local_actor.federated_url,
            'object' => distant_actor.federated_url,
          }
        end

        it 'processes the activity normally' do
          expect { described_class.dispatch_request(payload) }.to change(Fedipub::Following, :count).by(1)
        end
      end

      %w[Announce Like].each do |activity_type|
        context "when receiving a #{activity_type} of a distant Note unknown locally" do
          let(:note_url) { 'https://remote.example/notes/1' }
          let(:note) { { 'id' => note_url, 'type' => 'Note', 'content' => 'Boosted content', 'attributedTo' => distant_actor.federated_url } }
          let(:payload) do
            {
              'id'     => "https://remote.example/activities/#{activity_type.downcase}-1",
              'type'   => activity_type,
              'actor'  => distant_actor.federated_url,
              'object' => note_url,
            }
          end

          before do
            allow(Fediverse::Request).to receive(:dereference).with(note_url).and_return(note)
            allow(Fediverse::Request).to receive(:dereference).with(note).and_return(note)
          end

          it 'does not store the distant Note as a data entity' do
            expect { described_class.dispatch_request(payload) }.not_to change(Post, :count)
          end

          it 'records the activity with the actor as entity' do
            described_class.dispatch_request(payload)

            expect(Fedipub::Activity.find_by(federated_url: payload['id'])).to have_attributes(entity: distant_actor, action: activity_type)
          end

          it 'returns :duplicate when the same activity is received again' do
            described_class.dispatch_request(payload)

            expect(described_class.dispatch_request(payload)).to eq(:duplicate)
          end

          context 'when the distant Note would not be a valid entity' do
            let(:note) { { 'id' => note_url, 'type' => 'Note', 'content' => nil, 'attributedTo' => distant_actor.federated_url } }

            it 'still records the activity' do
              described_class.dispatch_request(payload)

              expect(Fedipub::Activity.find_by(federated_url: payload['id'])).to have_attributes(entity: distant_actor)
            end
          end

          context 'when the distant Note cannot be fetched' do
            before do
              allow(Fediverse::Request).to receive(:dereference).with(note_url).and_return(nil)
            end

            it 'records the activity with the actor as entity without storing the Note' do
              aggregate_failures do
                expect { described_class.dispatch_request(payload) }.not_to change(Post, :count)
                expect(Fedipub::Activity.find_by(federated_url: payload['id'])).to have_attributes(entity: distant_actor)
              end
            end
          end

          context 'when the distant Note is already stored locally' do
            let!(:post) { Post.create!(title: 'A post', content: 'Stored content', federated_url: note_url, fedipub_actor: distant_actor) }

            it 'records the activity with the stored entity' do
              described_class.dispatch_request(payload)

              expect(Fedipub::Activity.find_by(federated_url: payload['id'])).to have_attributes(entity: post)
            end
          end
        end
      end

      context 'when a host app overrides a built-in handler' do
        let(:payload) do
          {
            'id'     => 'https://example.com/activities/like-1',
            'type'   => 'Like',
            'actor'  => local_actor.federated_url,
            'object' => distant_actor.federated_url,
          }
        end

        let(:custom_handler) do
          Class.new do
            class << self
              # rubocop:disable Naming/PredicateMethod
              attr_reader :received_payload

              def handle_like_activity(activity)
                @received_payload = activity
                true
              end
              # rubocop:enable Naming/PredicateMethod
            end
          end
        end

        around do |example|
          handlers = described_class.class_variable_get(:@@handlers)
          original_like_handlers = handlers['Like'].deep_dup

          described_class.register_handler('Like', '*', custom_handler, :handle_like_activity)
          example.run

          handlers['Like'] = original_like_handlers
        end

        it 'dispatches to the overriding handler' do
          expect(described_class.dispatch_request(payload)).to be true
          expect(custom_handler.received_payload).to eq(payload)
        end
      end
    end

    describe '.maybe_forward' do
      let(:local_follower_actor) { FactoryBot.create(:user).fedipub_actor }

      before do
        Fedipub::Following.create! actor: local_follower_actor, target_actor: local_actor, status: :accepted
      end

      context 'when activity references a local collection and local object' do
        let(:payload) do
          {
            'id'     => 'https://remote.example/activities/forward-test',
            'type'   => 'Create',
            'actor'  => distant_actor.federated_url,
            'cc'     => [local_actor.followers_url],
            'object' => {
              'id'        => 'https://remote.example/replies/1',
              'type'      => 'Note',
              'inReplyTo' => local_actor.federated_url,
            },
          }
        end

        it 'forwards the activity' do
          allow(Fediverse::Notifier).to receive(:forward_activity)

          described_class.maybe_forward(payload)

          expect(Fediverse::Notifier).to have_received(:forward_activity).once
        end
      end

      context 'when activity references a local collection but no local object' do
        let(:payload) do
          {
            'id'     => 'https://remote.example/activities/no-local-object',
            'type'   => 'Create',
            'actor'  => distant_actor.federated_url,
            'cc'     => [local_actor.followers_url],
            'object' => {
              'id'        => 'https://remote.example/notes/1',
              'type'      => 'Note',
              'inReplyTo' => 'https://remote.example/notes/0',
            },
          }
        end

        it 'does not forward the activity' do
          allow(Fediverse::Notifier).to receive(:forward_activity)

          described_class.maybe_forward(payload)

          expect(Fediverse::Notifier).not_to have_received(:forward_activity)
        end
      end

      context 'when activity does not reference a local collection' do
        let(:payload) do
          {
            'id'     => 'https://remote.example/activities/no-forward',
            'type'   => 'Create',
            'cc'     => ['https://remote.example/users/someone/followers'],
            'object' => {
              'id'        => 'https://remote.example/replies/2',
              'type'      => 'Note',
              'inReplyTo' => local_actor.federated_url,
            },
          }
        end

        it 'does not forward the activity' do
          allow(Fediverse::Notifier).to receive(:forward_activity)

          described_class.maybe_forward(payload)

          expect(Fediverse::Notifier).not_to have_received(:forward_activity)
        end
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
        described_class.dispatch_request(payload, actor_id: local_actor.uuid)
        expect(Fedipub::ActivityHandlers::FollowHandler).to have_received(:perform).once
      end

      it 'does not dispatch activities coming from blocked users' do
        allow(Fedipub::ActivityHandlers::FollowHandler).to receive(:perform)
        local_actor.block! distant_actor
        described_class.dispatch_request(payload, actor_id: local_actor.uuid)
        expect(Fedipub::ActivityHandlers::FollowHandler).not_to have_received(:perform)
      end

      it 'lets blocked users undo their own block' do
        Fedipub::Block.create!(actor: distant_actor, blocked_actor: local_actor)
        local_actor.block! distant_actor
        undo_block = {
          'id'     => 'https://allowed.com/undo-block',
          'type'   => 'Undo',
          'actor'  => distant_actor.federated_url,
          'object' => { 'type' => 'Block', 'actor' => distant_actor.federated_url, 'object' => local_actor.federated_url },
        }
        allow(Fediverse::Request).to receive(:dereference).with(undo_block['object']).and_return(undo_block['object'])

        described_class.dispatch_request(undo_block, actor_id: local_actor.uuid)

        expect(local_actor.blocked_by?(distant_actor)).to be false
      end
    end
  end
end
