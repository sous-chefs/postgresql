#
# Cookbook:: postgresql
# Library:: sql/extension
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
      module Extension
        private

        include PostgreSQL::Cookbook::Utils
        include PostgreSQL::Cookbook::SqlHelpers::Connection

        include PostgreSQL::Cookbook::SqlHelpers::Utils

        def pg_extension(name)
          sql = <<~SQL
            SELECT e.extversion, n.nspname FROM pg_extension e
            JOIN pg_namespace n ON n.oid=e.extnamespace WHERE e.extname=$1
          SQL
          execute_sql_params(sql, [ name ], max_one_result: true)&.first
        end

        def create_extension(new_resource)
          sql = ["CREATE EXTENSION #{quoted_pg_name(new_resource.extension)}"]
          sql.push("SCHEMA #{quoted_pg_name(new_resource.schema)}") if new_resource.schema
          sql.push("VERSION #{pg_client.escape_literal(new_resource.version)}") if new_resource.version
          sql.push("FROM #{pg_client.escape_literal(new_resource.old_version)}") if new_resource.old_version
          sql.push('CASCADE') if new_resource.cascade
          execute_sql("#{sql.join(' ')};")
        end

        def update_extension(new_resource)
          execute_sql("ALTER EXTENSION #{quoted_pg_name(new_resource.extension)} UPDATE TO #{pg_client.escape_literal(new_resource.version)};")
        end

        def move_extension(new_resource)
          execute_sql("ALTER EXTENSION #{quoted_pg_name(new_resource.extension)} SET SCHEMA #{quoted_pg_name(new_resource.schema)};")
        end

        def drop_extension(new_resource)
          raise ArgumentError, 'cascade and restrict are mutually exclusive' if new_resource.cascade && new_resource.restrict

          sql = ["DROP EXTENSION #{quoted_pg_name(new_resource.extension)}"]
          sql.push('CASCADE') if new_resource.cascade
          sql.push('RESTRICT') if new_resource.restrict
          execute_sql("#{sql.join(' ')};")
        end
      end
    end
  end
end
