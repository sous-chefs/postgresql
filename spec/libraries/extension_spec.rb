require 'spec_helper'
require_relative '../../libraries/sql/extension'

RSpec.describe PostgreSQL::Cookbook::SqlHelpers::Extension do
  subject(:helper) { Class.new { include PostgreSQL::Cookbook::SqlHelpers::Extension }.new }
  let(:resource) { double(extension: 'uuid-ossp', version: '1.1', schema: 'Custom schema', cascade: false, restrict: true) }

  it 'drops a hyphenated extension' do
    expect(helper).to receive(:execute_sql).with('DROP EXTENSION "uuid-ossp" RESTRICT;')
    helper.send(:drop_extension, resource)
  end

  it 'rejects conflicting drop options' do
    allow(resource).to receive(:cascade).and_return(true)
    expect { helper.send(:drop_extension, resource) }.to raise_error(ArgumentError, /cascade/)
  end

  it 'updates an installed version' do
    allow(helper).to receive(:pg_client).and_return(double(escape_literal: "'1.1'"))
    expect(helper).to receive(:execute_sql).with(%(ALTER EXTENSION "uuid-ossp" UPDATE TO '1.1';))
    helper.send(:update_extension, resource)
  end

  it 'relocates into the requested schema' do
    expect(helper).to receive(:execute_sql).with('ALTER EXTENSION "uuid-ossp" SET SCHEMA "Custom schema";')
    helper.send(:move_extension, resource)
  end

  it 'returns nil when an extension is not installed' do
    allow(helper).to receive(:execute_sql_params).and_return(nil)
    expect(helper.send(:pg_extension, 'new')).to be_nil
  end
end
