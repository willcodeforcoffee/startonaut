# An extra tag of a widget, combined with the tags before it by a logical operator
class WidgetTag < ApplicationRecord
  # SQL for each operator, given the SQL of its two boolean operands
  OPERATORS = {
    "and" => ->(a, b) { "(#{a} AND #{b})" },
    "or" => ->(a, b) { "(#{a} OR #{b})" },
    "nand" => ->(a, b) { "(NOT (#{a} AND #{b}))" },
    "nor" => ->(a, b) { "(NOT (#{a} OR #{b}))" },
    "xor" => ->(a, b) { "(#{a} <> #{b})" },
    "xnor" => ->(a, b) { "(#{a} = #{b})" }
  }.freeze

  belongs_to :widget
  belongs_to :tag

  attribute :operator, :string, default: "and"

  validates :operator, inclusion: { in: OPERATORS.keys }

  def self.combine_sql(operator, left, right)
    OPERATORS.fetch(operator).call(left, right)
  end
end
