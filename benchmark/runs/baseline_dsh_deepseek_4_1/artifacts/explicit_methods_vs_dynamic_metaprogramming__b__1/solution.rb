class OrderStatus
  def initialize(status)
    @status = status
  end

  %i[pending paid cancelled].each do |state|
    define_method(:"#{state}?") do
      @status == state
    end
  end
end
