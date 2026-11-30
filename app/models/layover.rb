class Layover < ApplicationRecord
  belongs_to :chat

  validates :airport, presence: true
end
