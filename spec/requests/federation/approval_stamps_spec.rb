require 'rails_helper'

RSpec.describe 'Fedipub::Rails::Server::ApprovalStamps' do
  describe 'GET /federation/approval_stamps/:id' do
    it 'returns not found with bad UUID' do
      get "/federation/approval_stamps/#{SecureRandom.uuid}", headers: { accept: 'application/activity+json' }
      expect(response).to have_http_status :not_found
    end

    describe 'with a valid quoted object' do
      let(:user) { FactoryBot.create :user }
      let(:comment) { FactoryBot.create :comment, user: user }
      let(:auth) do
        Fedipub::ApprovalStamp.create(
          approval_type:          'QuoteAuthorization',
          fedipub_actor:          user.fedipub_actor,
          interaction_target:     comment,
          interacting_object_url: 'https://example.org/statuses/1'
        )
      end
      let(:json) { response.parsed_body }

      before do
        get "/federation/approval_stamps/#{auth.to_param}", headers: { accept: 'application/activity+json' }
      end

      it 'succeeds' do
        expect(response).to have_http_status :success
      end

      it 'has correct context' do
        expect(json.dig('@context', 1, 'interactingObject', '@id')).to eq 'gts:interactingObject'
      end

      it 'defines the QuoteAuthorization term' do
        expect(json.dig('@context', 1, 'QuoteAuthorization')).to eq 'https://w3id.org/fep/044f#QuoteAuthorization'
      end

      it 'has a QuoteAuthorization type' do
        expect(json['type']).to eq 'QuoteAuthorization'
      end

      it 'has an interactingObject' do
        expect(json['interactingObject']).to be_present
      end

      it 'has an interactionTarget' do
        expect(json['interactionTarget']).to eq comment.federated_url
      end
    end
  end
end
