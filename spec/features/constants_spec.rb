# frozen_string_literal: true

require_relative '../../lib/lowkey'

RSpec.describe 'The constants a file assigns' do
  it 'are noted by their full names' do
    file_proxy = Lowkey.load(File.expand_path('../fixtures/constants.rb', __dir__), cache: false)

    expect(file_proxy.constants).to contain_exactly('Point', 'Lowkey::Shapes::SIDES', 'Lowkey::Shapes::CORNERS')
  end

  it 'and the constants it uses are noted by the namespace they are used in' do
    file_proxy = Lowkey.load(File.expand_path('../fixtures/constants.rb', __dir__), cache: false)

    expect(file_proxy.dependencies).to contain_exactly(
      'Data', 'Lowkey::Shapes::SIDES', 'Lowkey::Shapes::Point', 'Lowkey::Shapes::Geometry',
      'Lowkey::Shapes::Geometry::ORIGIN', 'Float', 'Float::INFINITY',
      # Assigning "Lowkey::Shapes::CORNERS" looks up Lowkey::Shapes first.
      'Lowkey::Shapes::Lowkey', 'Lowkey::Shapes::Lowkey::Shapes'
    )
  end

  it 'are mapped to their file as its classes are' do
    file_path = File.expand_path('../fixtures/constants.rb', __dir__)
    Lowkey.load(file_path)

    expect(Lowkey['Point'].map(&:file_path)).to eq([file_path])
  end
end
