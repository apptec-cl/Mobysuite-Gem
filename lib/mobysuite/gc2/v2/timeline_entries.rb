module Mobysuite
  module GC2
    module V2
      class TimelineEntries < Resource
        def update(entry_id, changes)
          patch("timeline-entries/#{id(entry_id)}", changes)
        end
      end
    end
  end
end
