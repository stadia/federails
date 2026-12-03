require 'rails_helper'

RSpec.describe Fedipub::Concerns::HasInteractionPolicy do
  let(:object) { test_class.new }

  context 'with no policy configured' do
    let(:test_class) do
      Class.new do
        include Fedipub::Concerns::HasInteractionPolicy

        def fedipub_actor; end
      end
    end

    before do
      allow(object).to receive(:fedipub_actor).and_return(instance_double(Fedipub::Actor, federated_url: 'https://example.com/actor/1'))
    end

    it 'includes context' do
      expect(object.interaction_policy).to have_key(:@context)
    end

    it 'includes automatic approval in context' do
      expect(object.interaction_policy.dig(:@context, :automaticApproval)).to be_present
    end

    it 'defaults to advertising quote denial' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote)).to eq({ automaticApproval: ['https://example.com/actor/1'] })
    end
  end

  context 'with a static automatic approval policy configured' do
    let(:test_class) do
      Class.new do
        include Fedipub::Concerns::HasInteractionPolicy

        automatically_approve_quotes_from Fediverse::Collection::PUBLIC

        def fedipub_actor; end
      end
    end

    before do
      allow(object).to receive(:fedipub_actor).and_return(instance_double(Fedipub::Actor, federated_url: 'https://example.com/actor/1'))
    end

    it 'includes automatic approval in context' do
      expect(object.interaction_policy.dig(:@context, :automaticApproval)).to be_present
    end

    it 'does not include manual approval in context' do
      expect(object.interaction_policy.dig(:@context, :manualApproval)).to be_nil
    end

    it 'includes automatic approval details' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote, :automaticApproval)).to eq [Fediverse::Collection::PUBLIC]
    end

    it 'has no manual approval policy' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote)).not_to have_key(:manualApproval)
    end
  end

  context 'with a dynamic automatic approval policy configured' do
    let(:test_class) do
      Class.new do
        include Fedipub::Concerns::HasInteractionPolicy

        automatically_approve_quotes_from ->(_it) { Fediverse::Collection::PUBLIC }

        def fedipub_actor; end
      end
    end

    before do
      allow(object).to receive(:fedipub_actor).and_return(instance_double(Fedipub::Actor, federated_url: 'https://example.com/actor/1'))
    end

    it 'includes automatic approval details' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote, :automaticApproval)).to eq [Fediverse::Collection::PUBLIC]
    end
  end

  context 'with a static manual approval policy configured' do
    let(:test_class) do
      Class.new do
        include Fedipub::Concerns::HasInteractionPolicy

        manually_approve_quotes_from Fediverse::Collection::PUBLIC

        def fedipub_actor; end
      end
    end

    before do
      allow(object).to receive(:fedipub_actor).and_return(instance_double(Fedipub::Actor, federated_url: 'https://example.com/actor/1'))
    end

    it 'includes manual approval in context' do
      expect(object.interaction_policy.dig(:@context, :manualApproval)).to be_present
    end

    it 'does not include automatic approval in context' do
      expect(object.interaction_policy.dig(:@context, :automaticApproval)).to be_nil
    end

    it 'has a manual approval policy' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote, :manualApproval)).to eq [Fediverse::Collection::PUBLIC]
    end

    it 'has no automatic approval policy' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote)).not_to have_key(:automaticApproval)
    end
  end

  context 'with a dynamic manual approval policy configured' do
    let(:test_class) do
      Class.new do
        include Fedipub::Concerns::HasInteractionPolicy

        manually_approve_quotes_from ->(_obj) { Fediverse::Collection::PUBLIC }

        def fedipub_actor; end
      end
    end

    before do
      allow(object).to receive(:fedipub_actor).and_return(instance_double(Fedipub::Actor, federated_url: 'https://example.com/actor/1'))
    end

    it 'includes manual approval details' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote, :manualApproval)).to eq [Fediverse::Collection::PUBLIC]
    end

    it 'has no automatic approval policy' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote)).not_to have_key(:automaticApproval)
    end
  end

  context 'with both approval policies configured' do
    let(:test_class) do
      Class.new do
        include Fedipub::Concerns::HasInteractionPolicy

        automatically_approve_quotes_from ->(obj) { [obj.fedipub_actor.followers_url, obj.fedipub_actor.followings_url] }
        manually_approve_quotes_from Fediverse::Collection::PUBLIC

        def fedipub_actor; end
      end
    end

    before do
      allow(object).to receive(:fedipub_actor).and_return(instance_double(Fedipub::Actor,
                                                                          federated_url:  'https://example.com/actor/1',
                                                                          followers_url:  'https://example.com/actor/1/followers',
                                                                          followings_url: 'https://example.com/actor/1/followings'))
    end

    it 'includes manual approval details' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote, :manualApproval)).to eq [Fediverse::Collection::PUBLIC]
    end

    it 'includes automatic approval details' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote, :automaticApproval)).to eq [
        'https://example.com/actor/1/followers',
        'https://example.com/actor/1/followings',
      ]
    end
  end

  context 'with a dynamic policy returning nil' do
    let(:test_class) do
      Class.new do
        include Fedipub::Concerns::HasInteractionPolicy

        manually_approve_quotes_from ->(_obj) {}

        def fedipub_actor; end
      end
    end

    before do
      allow(object).to receive(:fedipub_actor).and_return(instance_double(Fedipub::Actor, federated_url: 'https://example.com/actor/1'))
    end

    it 'falls back to advertising quote denial' do
      expect(object.interaction_policy.dig(:interactionPolicy, :canQuote)).to eq({ automaticApproval: ['https://example.com/actor/1'] })
    end
  end
end
