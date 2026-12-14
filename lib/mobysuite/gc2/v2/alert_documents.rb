module Mobysuite
  module GC2
    module V2
      class AlertDocuments < Resource
        def list(filters = {})
          get('alert-documents', filters)
        end
      end
    end
  end
end
