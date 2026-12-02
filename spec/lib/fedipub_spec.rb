require 'rails_helper'

RSpec.describe Fedipub do
  describe '.logger' do
    around do |example|
      original_logger = described_class.logger
      example.run
      described_class.logger = original_logger
    end

    it 'returns the injected logger' do
      custom_logger = Logger.new($stdout)
      described_class.logger = custom_logger

      expect(described_class.logger).to be custom_logger
    end
  end

  describe '#data_entity_handlers_for' do
    it 'returns a list of configuration Hash' do
      result = described_class.data_entity_handlers_for 'CustomNote'

      aggregate_failures do
        expect(result).to be_a Array
        expect(result.first).to be_a Hash
      end
    end
  end

  describe '#data_entity_handled_on' do
    it 'returns a configuration Hash' do
      result = described_class.data_entity_handled_on :articles

      expect(result).to be_a Hash
    end
  end

  describe '#data_entity_handler_for' do
    it 'returns a configuration hash for data entities without an implemented handler check' do
      result = described_class.data_entity_handler_for({ 'type' => 'TestThing' })

      aggregate_failures do
        expect(result).to be_a Hash
        expect(result[:class]).to be Fixtures::Classes::FakeDataModel
      end
    end
  end
end
