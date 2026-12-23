#
# Cookbook:: postgresql
# Library:: sql/database
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#

require_relative '../_utils'
require_relative '_connection'
require_relative '_utils'

module PostgreSQL
  module Cookbook
    module SqlHelpers
      module Database
        private

        include PostgreSQL::Cookbook::Utils
        include PostgreSQL::Cookbook::SqlHelpers::Connection
        include Utils

        def pg_database(name)
          sql = <<~SQL
            SELECT d.*, pg_get_userbyid(d.datdba) AS owner_name, t.spcname AS tablespace_name
            FROM pg_database d JOIN pg_tablespace t ON t.oid = d.dattablespace
            WHERE d.datname=$1
          SQL
          database = execute_sql_params(sql, [ name ], max_one_result: true)&.first
          return unless database

          database.merge(map_pg_values!(database.slice('datallowconn', 'datistemplate')))
        end

        def pg_database?(name)
          !pg_database(name).nil?
        end

        def database_option(key, value)
          case key
          when :connection_limit
            "CONNECTION LIMIT #{Integer(value, 10)}"
          when :allow_connections, :is_template
            "#{key.to_s.upcase} #{value}"
          when :owner, :template, :tablespace
            "#{key.to_s.upcase} #{value == 'DEFAULT' ? 'DEFAULT' : quoted_pg_name(value)}"
          else
            literal = value.is_a?(Integer) || value == 'DEFAULT' ? value : pg_client.escape_literal(value)
            "#{key.to_s.upcase} #{literal}"
          end
        end

        def database_sql(resource, keys)
          options = keys.filter_map do |key|
            next unless resource.property_is_set?(key)
            database_option(key, resource.public_send(key))
          end
          statement = "DATABASE #{quoted_pg_name(resource.database)}"
          statement << " WITH #{options.join(' ')}" unless options.empty?
          "#{statement};"
        end

        def create_database(new_resource)
          keys = %i(owner template encoding strategy locale lc_collate lc_ctype icu_locale
                    locale_provider collation_version tablespace allow_connections connection_limit is_template)
          execute_sql("CREATE #{database_sql(new_resource, keys)}")
        end

        def update_database(new_resource)
          execute_sql("ALTER #{database_sql(new_resource, %i(allow_connections connection_limit is_template))}")
        end

        def update_database_owner(new_resource)
          execute_sql("ALTER DATABASE #{quoted_pg_name(new_resource.database)} OWNER TO #{quoted_pg_name(new_resource.owner)};")
        end

        def update_database_tablespace(new_resource)
          execute_sql("ALTER DATABASE #{quoted_pg_name(new_resource.database)} SET TABLESPACE #{quoted_pg_name(new_resource.tablespace)};")
        end

        def drop_database(new_resource)
          sql = "DROP DATABASE #{quoted_pg_name(new_resource.database)}"
          sql << ' WITH (FORCE)' if new_resource.force
          execute_sql("#{sql};")
        end
      end
    end
  end
end
