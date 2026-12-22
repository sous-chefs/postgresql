require 'spec_helper'
require 'tempfile'
require_relative '../../libraries/ident'

RSpec.describe PostgreSQL::Cookbook::IdentHelpers::PgIdent::PgIdentFile do
  subject(:file) { described_class.new }

  def mapping(system_user, database_user = 'postgres', comment = nil)
    PostgreSQL::Cookbook::IdentHelpers::PgIdent::PgIdentFileEntry.new(
      map_name: 'someuser_postgres', system_username: system_user, database_username: database_user, comment: comment
    )
  end

  it 'preserves multiple mappings on disk and converges without duplicates' do
    mappings = [mapping('someuser'), mapping('postgres'), mapping('someuser', 'reader')]
    mappings.each { |entry| file.add(entry) }
    expect(file.entries.size).to eq(3)

    Tempfile.create('pg_ident') do |config|
      config.write(file.to_s)
      config.flush
      loaded = described_class.read(config.path)
      mappings.reverse_each do |entry|
        expect(loaded.entry_for(entry)).to eql(entry)
        expect(loaded.add(entry)).to be(false)
      end
      expect(loaded.to_s).to eq(file.to_s)
    end
  end

  it 'matches independently of comments and removes only the requested mapping' do
    file.add(mapping('someuser'))
    file.add(mapping('postgres'))
    changed = mapping('someuser', 'postgres', '# updated')
    expect(file.add(changed)).to be(false)
    file.entry_for(changed).comment = changed.comment
    expect(file.entry_for(mapping('postgres')).comment).to be_nil
    file.remove(mapping('someuser'))
    expect(file.entries).to contain_exactly(eql(mapping('postgres')))
  end

  it 'refuses an ambiguous map-only lookup' do
    file.add(mapping('someuser'))
    file.add(mapping('postgres'))
    expect { file.entry('someuser_postgres') }.to raise_error(PostgreSQL::Cookbook::IdentHelpers::PgIdent::PgIdentFileDuplicateEntry)
  end
end
