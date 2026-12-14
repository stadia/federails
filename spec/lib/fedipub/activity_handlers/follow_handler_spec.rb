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

  describe '.perform' do
    let(:distant_following) do
      {
        'id'     => 'http://example.com/fake_following_request',
        'actor'  => local_actor.federated_url,
        'object' => distant_actor.federated_url,
      }
    end

    it 'creates the following' do
      expect do
        described_class.perform(distant_following)
      end.to change(Fedipub::Following, :count).by(1)
    end

    it 'does not dispatch the followed callback twice for a local actor follow' do
      local_target = FactoryBot.create(:user).fedipub_actor
      local_follow = {
        'id'     => 'http://example.com/local_follow_request',
        'actor'  => local_actor.federated_url,
        'object' => local_target.federated_url,
      }

      callback_invocations = 0
      original_accept_follow = User.instance_method(:accept_follow)
      User.send(:define_method, :accept_follow) do |follow, follow_activity:|
        callback_invocations += 1
        follow.accept!(follow_activity: follow_activity)
      end

      described_class.perform(local_follow)

      expect(callback_invocations).to eq(1)
    ensure
      User.send(:define_method, :accept_follow, original_accept_follow)
    end

    it 'treats duplicate follow requests as idempotent' do
      described_class.perform(distant_following)

      expect do
        described_class.perform(distant_following)
      end.not_to change(Fedipub::Following, :count)
    end

    context 'when the Following is already accepted and a new activity id arrives' do
      let(:inbound_follow) do
        {
          'id'     => 'https://remote.example/follows/original',
          'actor'  => distant_actor.federated_url,
          'object' => local_actor.federated_url,
        }
      end
      let(:duplicate_follow) do
        {
          'id'     => 'https://remote.example/follows/retry',
          'actor'  => distant_actor.federated_url,
          'object' => local_actor.federated_url,
        }
      end

      before do
        described_class.perform(inbound_follow)
        Fedipub::Following.find_by!(actor: distant_actor, target_actor: local_actor).update!(status: :accepted)
      end

      it 'creates a new Accept activity referencing the existing Follow activity' do
        expect do
          described_class.perform(duplicate_follow)
        end.to change(Fedipub::Activity.where(action: 'Accept'), :count).by(1)

        follow_activity = Fedipub::Activity.find_by!(actor: distant_actor, action: 'Follow', entity: local_actor)
        accept_activity = Fedipub::Activity.where(action: 'Accept').order(:created_at).last
        expect(accept_activity.entity).to eq(follow_activity)
        expect(accept_activity.actor).to eq(local_actor)
        expect(accept_activity.to).to eq([distant_actor.federated_url])
      end

      it 'does not create a duplicate Following' do
        expect do
          described_class.perform(duplicate_follow)
        end.not_to change(Fedipub::Following, :count)
      end
    end

    context 'when a duplicate Follow arrives for a still-pending Following' do
      let(:inbound_follow) do
        {
          'id'     => 'https://remote.example/follows/pending-original',
          'actor'  => distant_actor.federated_url,
          'object' => local_actor.federated_url,
        }
      end
      let(:duplicate_follow) do
        {
          'id'     => 'https://remote.example/follows/pending-retry',
          'actor'  => distant_actor.federated_url,
          'object' => local_actor.federated_url,
        }
      end

      before do
        described_class.perform(inbound_follow)
      end

      it 'does not send an Accept' do
        expect do
          described_class.perform(duplicate_follow)
        end.not_to change(Fedipub::Activity.where(action: 'Accept'), :count)
      end
    end

    it 'creates a Follow activity before callbacks can accept the follow' do
      inbound_follow = {
        'id'     => 'https://remote.example/follows/1',
        'actor'  => distant_actor.federated_url,
        'object' => local_actor.federated_url,
      }

      expect do
        described_class.perform(inbound_follow)
      end.to change(Fedipub::Activity.where(action: 'Follow'), :count).by(1)

      follow_activity = Fedipub::Activity.find_by!(
        actor:  distant_actor,
        action: 'Follow',
        entity: local_actor
      )
      expect(follow_activity.to).to eq([local_actor.federated_url])
    end
  end

  describe '.dispatch_request for inbound Follow with eager acceptance' do
    let(:remote_actor) { FactoryBot.create :distant_actor }
    let(:payload) do
      {
        'id'     => 'https://remote.example/activities/follow-1',
        'type'   => 'Follow',
        'actor'  => remote_actor.federated_url,
        'object' => local_actor.federated_url,
        'to'     => [local_actor.federated_url],
      }
    end

    before do
      allow(Fediverse::Request).to receive(:dereference) do |value|
        case value
        when payload['object']
          { 'id' => local_actor.federated_url, 'type' => 'Person' }
        when payload['actor']
          { 'id' => remote_actor.federated_url, 'type' => 'Person' }
        else
          value
        end
      end
    end

    around do |example|
      original_accept_follow = User.instance_method(:accept_follow)
      User.send(:define_method, :accept_follow) do |follow, follow_activity:|
        follow.accept!(follow_activity: follow_activity)
      end
      example.run
    ensure
      begin
        User.send(:define_method, :accept_follow, original_accept_follow)
      rescue StandardError => e
        Fedipub.logger.error { "Failed to restore User#accept_follow in spec: #{e.message}" }
        raise
      end
    end

    it 'records the inbound Follow before accept! tries to reference it' do
      expect { Fediverse::Inbox.dispatch_request(payload) }.not_to raise_error

      follow_activity = Fedipub::Activity.find_by!(
        actor:         remote_actor,
        action:        'Follow',
        entity:        local_actor,
        federated_url: payload['id']
      )
      accept_activity = Fedipub::Activity.find_by!(action: 'Accept', actor: local_actor)

      expect(accept_activity.entity).to eq(follow_activity)
      expect(accept_activity.to).to eq([remote_actor.federated_url])
    end

    it 'does not enqueue delivery jobs for the remote Follow activity' do
      expect { Fediverse::Inbox.dispatch_request(payload) }.to have_enqueued_job(Fedipub::NotifyInboxJob).exactly(1).times
    end
  end

  describe '.dispatch_followed_callback compatibility' do
    let(:follow) { Fedipub::Following.create!(actor: distant_actor, target_actor: local_actor) }
    let(:follow_activity) do
      Fedipub::Activity.create!(
        actor:         distant_actor,
        action:        'Follow',
        entity:        local_actor,
        federated_url: 'https://remote.example/activities/follow-compat',
        to:            [local_actor.federated_url]
      )
    end

    it 'passes follow_activity to keyword-capable callbacks' do
      modern_host_class = Class.new do
        extend Fedipub::Concerns::GenericActorEntity::ClassMethods

        after_followed :accept_follow

        def accept_follow(follow, follow_activity:)
          [follow, follow_activity]
        end
      end

      instance = modern_host_class.new
      result = modern_host_class.send(:dispatch_followed_callback, instance, follow, follow_activity: follow_activity)
      expect(result).to eq([follow, follow_activity])
    end

    it 'falls back to the legacy one-argument callback shape' do
      legacy_host_class = Class.new do
        extend Fedipub::Concerns::GenericActorEntity::ClassMethods

        after_followed :accept_follow

        def accept_follow(follow)
          follow
        end
      end

      instance = legacy_host_class.new
      result = legacy_host_class.send(:dispatch_followed_callback, instance, follow, follow_activity: follow_activity)
      expect(result).to eq(follow)
    end

    it 'returns without raising when after_followed is not configured' do
      host_class = Class.new do
        extend Fedipub::Concerns::GenericActorEntity::ClassMethods
      end

      expect do
        host_class.send(:dispatch_followed_callback, host_class.new, follow, follow_activity: follow_activity)
      end.not_to raise_error
    end

    it 'raises NoMethodError when the configured callback is not defined on the instance' do
      host_class = Class.new do
        extend Fedipub::Concerns::GenericActorEntity::ClassMethods

        after_followed :missing_callback
      end

      expect do
        host_class.send(:dispatch_followed_callback, host_class.new, follow, follow_activity: follow_activity)
      end.to raise_error(NoMethodError, /missing_callback/)
    end
  end
end
