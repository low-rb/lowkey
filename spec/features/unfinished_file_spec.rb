# frozen_string_literal: true

require_relative '../../lib/lowkey'

RSpec.describe 'A file with a syntax error' do
  it 'is mapped so Ruby can report the error when the file is loaded' do
    file_proxy = Lowkey.load(File.expand_path('../fixtures/unfinished.rb', __dir__), cache: false)

    expect(file_proxy.definitions.keys).to include('Unfinished')
  end
end
