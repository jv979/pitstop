# Seed do PitStop: usuário de teste com 3 escalas.
# Rodar com: rails db:seed (pode rodar mais de uma vez, ele recria as escalas)
# A senha vem do .env: SEED_PASSWORD=...

puts "Criando usuário de teste..."
user = User.find_or_create_by!(email: "teste@pitstop.com") do |u|
  u.password = ENV.fetch("SEED_PASSWORD")
end

puts "Apagando as escalas antigas do usuário de teste..."
user.chats.destroy_all

escalas = [
  {
    title: "Amsterdã",
    criada: Time.zone.local(2026, 11, 30, 9, 0),
    pergunta: "Escala em Amsterdã, chego 08:10 e saio 17:25 pra Bangkok. Dá pra sair?",
    resposta: "Dá, sim. São 9h15 entre os voos. Tirando imigração (30 min), trem até a Centraal (25 min), " \
              "volta (30 min) e 2 h no portão, sobram 5h50 na cidade.\n\n" \
              "09:20 Canais do Jordaan\n11:00 Stroopwafel no Albert Cuyp\n12:00 Rijksmuseum\n\n" \
              "Pegue o trem de volta às 14:55.",
    layover: { airport: "AMS", layover_minutes: 555, itinerary_minutes: 350,
               recommendations: "Canais do Jordaan, Albert Cuyp, Rijksmuseum. Trem de volta às 14:55." }
  },
  {
    title: "Lisboa",
    criada: Time.zone.local(2026, 11, 28, 14, 0),
    pergunta: "Conexão em Lisboa, chego 10:20 e saio 17:00. Vale sair?",
    resposta: "Vale. São 6h40 entre os voos. Com metrô até o centro (35 min cada lado), imigração e 2 h no portão, " \
              "ficam 3h05 na cidade.\n\n" \
              "11:30 Baixa e Praça do Comércio\n12:30 Almoço na Alfama\n13:45 Miradouro de Santa Luzia\n\n" \
              "Pegue o metrô de volta às 14:35.",
    layover: { airport: "LIS", layover_minutes: 400, itinerary_minutes: 185,
               recommendations: "Baixa, Alfama, Miradouro de Santa Luzia. Metrô de volta às 14:35." }
  },
  {
    title: "Istambul",
    criada: Time.zone.local(2026, 11, 25, 2, 0),
    pergunta: "Tenho 4h30 em Istambul de madrugada, chego 01:40. Dá pra ver alguma coisa?",
    resposta: "Não compensa sair. O aeroporto fica a uns 50 min do centro, a imigração costuma demorar " \
              "de madrugada e você precisa estar no portão 2 h antes. Sobraria menos de meia hora na cidade.\n\n" \
              "Dentro do aeroporto: o lounge público do terminal internacional e o mercado de especiarias do duty free.",
    layover: { airport: "IST", layover_minutes: 270, itinerary_minutes: 0,
               recommendations: "Permanecer no aeroporto: lounge público e duty free." }
  }
]

escalas.each do |dados|
  chat = user.chats.create!(title: dados[:title], created_at: dados[:criada])
  chat.messages.create!(role: "user", content: dados[:pergunta], created_at: dados[:criada])
  chat.messages.create!(role: "assistant", content: dados[:resposta], created_at: dados[:criada] + 20)
  chat.create_layover!(dados[:layover])
  puts "  #{dados[:layover][:airport]} · #{dados[:title]}"
end

puts "Pronto: #{user.chats.count} escalas para #{user.email}"
