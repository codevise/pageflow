require 'spec_helper'

module Pageflow
  describe ZencoderApi do
    describe '#get_info' do
      it 'returns state and progress for successful response' do
        allow(Zencoder::Job).to receive(:progress)
          .and_return(zencoder_response(code: 200,
                                        body: {'state' => 'processing', 'progress' => 30}))

        info = ZencoderApi.new.get_info(5)

        expect(info).to eq(state: 'processing', progress: 30, finished: false)
      end

      it 'raises recoverable error for server error without error messages' do
        allow(Zencoder::Job).to receive(:progress)
          .and_return(zencoder_response(code: 503, body: 'Service Unavailable'))

        expect {
          ZencoderApi.new.get_info(5)
        }.to raise_error(ZencoderApi::RecoverableError, /503/)
      end

      it 'raises recoverable error when rate limited' do
        allow(Zencoder::Job).to receive(:progress)
          .and_return(zencoder_response(code: 429, body: ''))

        expect {
          ZencoderApi.new.get_info(5)
        }.to raise_error(ZencoderApi::RecoverableError, /429/)
      end

      it 'raises unrecoverable error with messages for client error' do
        allow(Zencoder::Job).to receive(:progress)
          .and_return(zencoder_response(code: 404, body: {'errors' => ['Job not found']}))

        expect {
          ZencoderApi.new.get_info(5)
        }.to raise_error(ZencoderApi::UnrecoverableError, /Job not found/)
      end
    end

    describe '#create_job' do
      it 'raises recoverable error for server error' do
        definition = double(input_s3_url: 's3://bucket/input', outputs: [])
        allow(Zencoder::Job).to receive(:create)
          .and_return(zencoder_response(code: 502, body: ''))

        expect {
          ZencoderApi.new.create_job(definition)
        }.to raise_error(ZencoderApi::RecoverableError)
      end
    end

    describe '#get_details' do
      it 'raises recoverable error for server error' do
        allow(Zencoder::Job).to receive(:details)
          .and_return(zencoder_response(code: 500, body: ''))

        expect {
          ZencoderApi.new.get_details(5)
        }.to raise_error(ZencoderApi::RecoverableError)
      end
    end

    def zencoder_response(code:, body:)
      Zencoder::Response.new(code:, body:)
    end
  end
end
