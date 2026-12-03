require 'rails_helper'

RSpec.describe Fedipub::Concerns::QuoteRequest do
  let(:post) { FactoryBot.create :post }
  let(:quoter) { FactoryBot.create :distant_actor }
  let!(:request) do
    Fedipub::Activity.create(
      action:     'QuoteRequest',
      actor:      quoter,
      entity:     post,
      instrument: 'https://example.com/user/bob/quotes/1'
    )
  end

  context 'when accepting the request' do
    it 'creates approval stamp' do
      expect { request.accept_quote_request! }.to change(Fedipub::ApprovalStamp, :count).by(1)
    end

    it 'creates QuoteAuthorization approval stamp' do
      request.accept_quote_request!
      approval = Fedipub::ApprovalStamp.last
      expect(approval.approval_type).to eq 'QuoteAuthorization'
    end

    it 'QuoteAuthorization interaction_target should refer to the quoted post' do
      request.accept_quote_request!
      approval = Fedipub::ApprovalStamp.last
      expect(approval.interaction_target).to eq post
    end

    it 'QuoteAuthorization interacting_object_url should refer to the quoting post' do
      request.accept_quote_request!
      approval = Fedipub::ApprovalStamp.last
      expect(approval.interacting_object_url).to eq request.instrument
    end

    it 'QuoteAuthorization interacting_object_url refers to an embedded quoting post by its id' do
      request.update!(instrument: { 'id' => 'https://example.com/user/bob/quotes/1', 'type' => 'Note' })
      request.accept_quote_request!
      expect(Fedipub::ApprovalStamp.last.interacting_object_url).to eq 'https://example.com/user/bob/quotes/1'
    end

    it 'creates an activity' do
      expect { request.accept_quote_request! }.to change(Fedipub::Activity, :count).by(1)
    end

    it 'creates Accept activity' do
      request.accept_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.action).to eq 'Accept'
    end

    it 'sends Accept to quoter' do
      request.accept_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.to).to eq [quoter.federated_url]
    end

    it 'refers to quote request' do
      request.accept_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.entity).to eq request
    end

    it 'refers to approval stamp in result' do
      request.accept_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.result).to eq "http://localhost/federation/approval_stamps/#{Fedipub::ApprovalStamp.last.uuid}"
    end
  end

  context 'when rejecting the request' do
    it 'does not create approval stamp' do
      expect { request.reject_quote_request! }.not_to change(Fedipub::ApprovalStamp, :count)
    end

    it 'creates an activity' do
      expect { request.reject_quote_request! }.to change(Fedipub::Activity, :count).by(1)
    end

    it 'creates Reject activity' do
      request.reject_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.action).to eq 'Reject'
    end

    it 'sends to quoter' do
      request.reject_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.to).to eq [quoter.federated_url]
    end

    it 'refers to quote request' do
      request.reject_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.entity).to eq request
    end

    it 'does not have a result' do
      request.reject_quote_request!
      accept = Fedipub::Activity.last
      expect(accept.result).to be_nil
    end
  end
end
