module Mobysuite
  module GC2
    module V2
      class Analytics < Resource
        def assets_by_status(filters = {})
          get('analytics/assets-by-status', filters)
        end

        def assignments(filters = {})
          get('analytics/assignments', filters)
        end

        def available_assets(filters = {})
          get('analytics/available-assets', filters)
        end

        def consolidated(filters = {})
          get('analytics/consolidated', filters)
        end

        def customer_profile(filters = {})
          get('analytics/customer-profile', filters)
        end

        def inventory(filters = {})
          get('analytics/inventory', filters)
        end

        def lead_activities(filters = {})
          get('analytics/lead-activities', filters)
        end

        def lead_entries(filters = {})
          get('analytics/lead-entries', filters)
        end

        def pep_ros_customers(filters = {})
          get('analytics/pep-ros-customers', filters)
        end

        def pipeline_by_executive(filters = {})
          get('analytics/pipeline-by-executive', filters)
        end

        def price_per_area(filters = {})
          get('analytics/price-per-area', filters)
        end

        def quote_conversion(filters = {})
          get('analytics/quote-conversion', filters)
        end

        def quotes_by_hour(filters = {})
          get('analytics/quotes-by-hour', filters)
        end

        def quotes_by_month(filters = {})
          get('analytics/quotes-by-month', filters)
        end

        def quotes_by_project(filters = {})
          get('analytics/quotes-by-project', filters)
        end

        def reversal_reasons(filters = {})
          get('analytics/reversal-reasons', filters)
        end

        def reversals_by_month(filters = {})
          get('analytics/reversals-by-month', filters)
        end

        def reversals_by_project(filters = {})
          get('analytics/reversals-by-project', filters)
        end

        def sales_executives_contracts(user_id, filters = {})
          get("analytics/sales-executives/#{id(user_id)}/contracts", filters)
        end

        def sales_executives(filters = {})
          get('analytics/sales-executives', filters)
        end

        def sales_executives_top(filters = {})
          get('analytics/sales-executives/top', filters)
        end

        def sales_funnel(filters = {})
          get('analytics/sales-funnel', filters)
        end

        def sales_funnel_monthly(filters = {})
          get('analytics/sales-funnel/monthly', filters)
        end

        def sales_velocity(filters = {})
          get('analytics/sales-velocity', filters)
        end

        def sales_velocity_monthly(filters = {})
          get('analytics/sales-velocity/monthly', filters)
        end

        def task_tracking(filters = {})
          get('analytics/task-tracking', filters)
        end

        def utm_campaigns(filters = {})
          get('analytics/utm-campaigns', filters)
        end

        def utm_sources(filters = {})
          get('analytics/utm-sources', filters)
        end

        def web_activity_monthly(filters = {})
          get('analytics/web-activity/monthly', filters)
        end
      end
    end
  end
end
