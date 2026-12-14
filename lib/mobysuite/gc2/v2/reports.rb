module Mobysuite
  module GC2
    module V2
      class Reports < Resource
        def create(data)
          write('reports', data)
        end

        def find(report_id)
          get("reports/#{segment(report_id)}")
        end
      end
    end
  end
end
