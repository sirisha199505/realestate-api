Sequel.migration do
  change do
    # Holds only the sale status. Plot sizes and map positions live in the frontend (layoutData.js).
    # A plot without a row still has its default status from the DTCP layout.
    create_table(:plots) do
      Integer  :plot_no, primary_key: true
      String   :status,  null: false
      Integer  :updated_by
      DateTime :updated_at, default: Sequel::CURRENT_TIMESTAMP
    end
  end
end
