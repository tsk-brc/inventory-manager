class StockMovementService
  attr_reader :movement, :error

  def initialize(params:, user:)
    @params = params
    @user = user
  end

  def call
    ActiveRecord::Base.transaction do
      @movement = build_movement
      # 在庫の行を作る前に検証する。商品や倉庫が空のまま進むと、在庫の行の作成がNOT NULL違反になり500エラーになる
      movement.validate!
      inventory = lock_inventory

      adjust_quantity!(inventory)

      movement.save!
      inventory.save!
    end

    true
  rescue ActiveRecord::RecordInvalid => e
    @error = e.record.errors.full_messages.to_sentence
    false
  rescue InsufficientStockError => e
    @error = e.message
    false
  end

  private

  def build_movement
    StockMovement.new(@params.merge(user: @user))
  end

  # ロックせずに読むと、同時に動いた入出庫が同じ在庫数から計算し、後から保存した方が先の更新を上書きする
  def lock_inventory
    key = { product_id: movement.product_id, warehouse_id: movement.warehouse_id }
    inventory = Inventory.lock.find_by(key)
    return inventory if inventory
    # 在庫の行がない出庫は在庫不足で必ず失敗するので、行は作らない
    return Inventory.new(key) if movement.outbound?

    # 同時に入庫した別のトランザクションが先に行を作ることがある。
    # create!だと一意制約違反でトランザクションごと失敗するので、ON CONFLICT DO NOTHINGで作ってから読む。
    # 商品と倉庫は入出庫の検証で確かめ済みなので、在庫の検証を飛ばしてよい
    Inventory.insert(key, unique_by: %i[product_id warehouse_id]) # rubocop:disable Rails/SkipsModelValidations
    Inventory.lock.find_by!(key)
  end

  def adjust_quantity!(inventory)
    case movement.operation_type
    when 'inbound'
      inventory.quantity += movement.quantity
    when 'outbound'
      new_quantity = inventory.quantity - movement.quantity
      if new_quantity.negative?
        raise InsufficientStockError, I18n.t('stock_movement_service.insufficient_stock',
                                             current: inventory.quantity, requested: movement.quantity)
      end

      inventory.quantity = new_quantity
    end
  end

  class InsufficientStockError < StandardError; end
end
