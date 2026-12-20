FactoryBot.define do
  factory :page do
    sequence(:name) { |n| "Page #{n}" }
    association :user
  end
end
