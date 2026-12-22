FactoryBot.define do
  factory :tag_widget do
    association :page
    tag { association :tag, user: page.user }
  end

  factory :feed_widget do
    association :page
    tag { association :tag, user: page.user }
  end

  factory :today_widget do
    association :page
  end
end
