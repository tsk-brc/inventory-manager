require 'rails_helper'

RSpec.describe StockMovementService do
  let(:user) { create(:user) }
  let(:product) { create(:product) }
  let(:warehouse) { create(:warehouse) }

  describe '#call' do
    context 'with inbound movement' do
      let(:params) do
        { product_id: product.id, warehouse_id: warehouse.id, quantity: 50, operation_type: 'inbound',
          reason: 'Initial stock' }
      end

      it 'creates a stock movement and inventory record' do
        service = described_class.new(params: params, user: user)

        expect { service.call }.to change(StockMovement, :count).by(1)
                                                                .and change(Inventory, :count).by(1)

        inventory = Inventory.find_by(product: product, warehouse: warehouse)
        expect(inventory.quantity).to eq(50)
      end

      it 'increments existing inventory' do
        create(:inventory, product: product, warehouse: warehouse, quantity: 30)
        service = described_class.new(params: params, user: user)

        expect { service.call }.not_to change(Inventory, :count)

        inventory = Inventory.find_by(product: product, warehouse: warehouse)
        expect(inventory.quantity).to eq(80)
      end
    end

    context 'with outbound movement' do
      let!(:inventory) { create(:inventory, product: product, warehouse: warehouse, quantity: 100) }
      let(:params) do
        { product_id: product.id, warehouse_id: warehouse.id, quantity: 30, operation_type: 'outbound',
          reason: 'Order fulfillment' }
      end

      it 'creates a movement and decrements inventory' do
        service = described_class.new(params: params, user: user)
        expect(service.call).to be true

        expect(inventory.reload.quantity).to eq(70)
      end

      it 'fails when stock is insufficient' do
        params[:quantity] = 200
        service = described_class.new(params: params, user: user)

        expect(service.call).to be false
        expect(service.error).to include('在庫が不足しています')
        expect(inventory.reload.quantity).to eq(100)
      end
    end

    context 'with outbound movement and no inventory record' do
      it 'fails without creating an inventory record' do
        params = { product_id: product.id, warehouse_id: warehouse.id, quantity: 1, operation_type: 'outbound' }
        service = described_class.new(params: params, user: user)

        expect { service.call }.not_to change(Inventory, :count)
        expect(service.error).to include('在庫が不足しています（現在: 0')
      end
    end

    context 'with invalid params' do
      it 'returns false and sets error' do
        service = described_class.new(params: { quantity: -1 }, user: user)

        expect(service.call).to be false
        expect(service.error).to be_present
      end
    end

    context 'when movements run concurrently' do
      # テストをトランザクションで包むと全スレッドが同じ接続を使い、競合もロック待ちも起きない
      self.use_transactional_tests = false

      # CIではテスト用のDBにseedデータが入っているので、全件ではなくこのテストで作ったものだけを消す
      after do
        StockMovement.where(product: product).delete_all
        Inventory.where(product: product).delete_all
        [product, warehouse, user].each(&:delete)
      end

      # 全スレッドが在庫を読み終えてから書き込ませ、競合を確実に起こす。
      # ロックで読むのを待たされるスレッドがいると揃わないので、待つのは1秒まで
      def build_racing_services(params_list)
        latch = Concurrent::CountDownLatch.new(params_list.size)
        params_list.map do |params|
          described_class.new(params: params, user: user).tap do |service|
            allow(service).to receive(:adjust_quantity!).and_wrap_original do |original, *args|
              latch.count_down
              latch.wait(1)
              original.call(*args)
            end
          end
        end
      end

      def call_in_threads(services)
        threads = services.map do |service|
          Thread.new do
            Thread.current.report_on_exception = false
            ActiveRecord::Base.connection_pool.with_connection { service.call }
          end
        end
        threads.map { |thread| thread.join(10) ? thread.value : raise('service call timed out') }
      end

      it 'lets only one of two outbound movements succeed when stock covers just one' do
        inventory = create(:inventory, product: product, warehouse: warehouse, quantity: 10)
        params = { product_id: product.id, warehouse_id: warehouse.id, quantity: 8, operation_type: 'outbound' }
        services = build_racing_services([params, params.dup])

        results = call_in_threads(services)

        expect(results).to contain_exactly(true, false)
        expect(services.filter_map(&:error)).to contain_exactly(a_string_including('在庫が不足しています'))
        expect(inventory.reload.quantity).to eq(2)
        expect(StockMovement.outbound.where(product: product, warehouse: warehouse).sum(:quantity)).to eq(8)
      end

      it 'adds both inbound movements to one new inventory record' do
        params = { product_id: product.id, warehouse_id: warehouse.id, quantity: 5, operation_type: 'inbound' }

        results = call_in_threads(build_racing_services([params, params.dup]))

        expect(results).to eq([true, true])
        expect(Inventory.where(product: product, warehouse: warehouse).pluck(:quantity)).to eq([10])
      end
    end
  end
end
