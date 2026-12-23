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

RSpec.describe 'PostgreSQL database lifecycle' do
  subject(:helper) { Class.new { include PostgreSQL::Cookbook::SqlHelpers::Database }.new }
  let(:settings) { { database: 'Case "A"', action: %i(create update), connection_limit: '0', allow_connections: false } }
  let(:resource) do
    values = settings
    double(**values).tap { |r| allow(r).to receive(:property_is_set?) { |key| values.key?(key) } }
  end

  it 'forces drop with a single terminated statement' do
    settings[:force] = true
    expect(helper).to receive(:execute_sql).with('DROP DATABASE "Case ""A""" WITH (FORCE);')
    helper.send(:drop_database, resource)
  end

  it 'respects explicit options without changing subsequent actions' do
    settings.merge!(owner: 'DEFAULT', template: 'DEFAULT', encoding: 6)
    expect(helper).to receive(:execute_sql).with('CREATE DATABASE "Case ""A""" WITH OWNER DEFAULT TEMPLATE DEFAULT ENCODING 6 ALLOW_CONNECTIONS false CONNECTION LIMIT 0;')
    helper.send(:create_database, resource)
    expect(resource.action).to eq(%i(create update))
  end

  it 'limits updates to requested settings' do
    settings.delete(:allow_connections)
    expect(helper).to receive(:execute_sql).with('ALTER DATABASE "Case ""A""" WITH CONNECTION LIMIT 0;')
    helper.send(:update_database, resource)
  end

  it 'quotes owner and tablespace names' do
    settings.merge!(owner: 'Reporting User', tablespace: 'Cold data')
    expect(helper).to receive(:execute_sql).with('ALTER DATABASE "Case ""A""" OWNER TO "Reporting User";')
    expect(helper).to receive(:execute_sql).with('ALTER DATABASE "Case ""A""" SET TABLESPACE "Cold data";')
    helper.send(:update_database_owner, resource)
    helper.send(:update_database_tablespace, resource)
  end

  it 'keeps text names intact when mapping catalog booleans' do
    row = { 'datname' => 't', 'datallowconn' => 'f', 'datistemplate' => 't', 'owner_name' => 'f' }
    allow(helper).to receive(:execute_sql_params).and_return([row])
    expect(helper.send(:pg_database, 't')).to include('datname' => 't', 'datallowconn' => false, 'datistemplate' => true, 'owner_name' => 'f')
  end
end
