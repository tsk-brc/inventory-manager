class AddAdminAndLockableToUsers < ActiveRecord::Migration[8.1]
  def change
    change_table :users, bulk: true do |t|
      t.boolean :admin, null: false, default: false
      t.integer :failed_attempts, null: false, default: 0
      t.datetime :locked_at
    end
  end
end
