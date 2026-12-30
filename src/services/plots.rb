class App::Services::Plots < App::Services::Base
  STATUSES = %w[available booked sold mortgaged].freeze
  PLOT_NOS = (1..96).freeze

  # Public — the layout map needs the live status of each plot
  def list
    return_success(App.db[:plots].order(:plot_no).select(:plot_no, :status).all)
  end

  # Admin — body: { plots: [{ plot_no: 12, status: 'sold' }, ...] }
  def update_statuses
    changes = qs[:plots]
    return_errors!('plots must be a non-empty list') unless changes.is_a?(Array) && changes.any?

    rows = changes.map do |c|
      no     = c.is_a?(Hash) ? c[:plot_no].to_i : 0
      status = c.is_a?(Hash) ? c[:status].to_s : ''
      return_errors!("Invalid plot number: #{no}") unless PLOT_NOS.cover?(no)
      return_errors!("Invalid status. Allowed: #{STATUSES.join(', ')}") unless STATUSES.include?(status)
      { plot_no: no, status: status, updated_by: App.cu.id, updated_at: Time.now }
    end

    App.db.transaction do
      rows.each do |row|
        App.db[:plots]
          .insert_conflict(target: :plot_no, update: row.reject { |k, _| k == :plot_no })
          .insert(row)
      end
    end
    list
  end

  def self.fields
    { save: [] }
  end
end
