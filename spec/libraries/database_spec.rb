require 'spec_helper'
require_relative '../../libraries/sql/database'

RSpec.describe PostgreSQL::Cookbook::SqlHelpers::Database do
  subject(:helper) do
    Class.new do
      include PostgreSQL::Cookbook::SqlHelpers::Database
    end.new
  end

  it 'preserves mixed case when dropping a database' do
    resource = double(database: 'MixedCase', action: [:drop], force: false)
    expect(helper).to receive(:execute_sql).with('DROP DATABASE "MixedCase";')
    helper.send(:drop_database, resource)
  end
end
