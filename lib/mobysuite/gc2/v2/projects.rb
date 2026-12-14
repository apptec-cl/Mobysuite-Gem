module Mobysuite
  module GC2
    module V2
      class Projects < Resource
        include Paginated

        def list(filters = {})
          get('projects', filters)
        end

        def find(project_id)
          get("projects/#{id(project_id)}")
        end

        def asset_types(project_id)
          get("projects/#{id(project_id)}/asset-types")
        end

        def phases(project_id)
          get("projects/#{id(project_id)}/phases")
        end

        def uf_values(project_id, filters = {})
          get("projects/#{id(project_id)}/uf-values", filters)
        end
      end
    end
  end
end
