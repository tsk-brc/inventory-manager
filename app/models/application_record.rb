class ApplicationRecord < ActiveRecord::Base
  primary_abstract_class

  def self.contains_pattern(keyword)
    # stripは全角スペースを取り除かない
    "%#{sanitize_sql_like(keyword.gsub(/\A[[:space:]]+|[[:space:]]+\z/, ''))}%"
  end
end
