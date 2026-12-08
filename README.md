# Быстрый подсчёт / Fast Score

Мод для [Balatro](https://www.playbalatro.com/), который пропускает долгую анимацию подсчёта
руки и ничего не меняет в самой игре.

*English version below.*

## Что делает

Когда вы играете руку с кучей стальных карт, красных печатей, полихрома и джокеров, подсчёт
может идти минуту и дольше. Fast Score даёт кнопку **«Пропустить»**: нажали, и подсчёт сразу
закончен. Можно настроить, чтобы он пропускал сам: всегда или через несколько секунд
(посмотрели немного, надоело, дальше).

**Пропуск ничего не теряет.** Мод не выкидывает ни одного шага подсчёта, а прокручивает их
все до конца так быстро, как может компьютер. Деньги от джокеров и золотых печатей, копия
карты от DNA, повторные срабатывания, разбитые стеклянные карты, рост джокеров (Ride the Bus,
Hiker, Vampire…) срабатывают так же и в том же порядке. Счёт тот же, деньги те же, колода та же.

Пропускается только сыгранная рука, пока она считается. Раздача новых карт, конец раунда и
магазин идут как обычно.

**В кооперативе с Balatro Duo** пропущенная рука всё равно занимает не меньше 1 секунды от
нажатия «Сыграть». За это время до вас успевает дойти сообщение напарника «я тоже играю руку»,
и раунд не закроется без его очков.

## Настройки

Steamodded → **Моды → Fast Score → Config**:

| Настройка | Варианты | По умолчанию |
|---|---|---|
| Кнопка «Пропустить» | Нет / Сразу / через 1, 2, 3, 5, 10 с | Сразу |
| Пропускать само | Никогда / Всегда / через 2, 3, 5, 10, 20, 30 с | Никогда |
| Без звуков при пропуске | вкл / выкл | вкл |

Примеры:

- **Только кнопка:** «Кнопка: Сразу», «Пропускать само: Никогда».
- **Всегда без анимации:** «Пропускать само: Всегда».
- **Посмотреть и обрезать:** «Пропускать само: через 5 с». Первые 5 секунд подсчёт идёт как
  обычно, потом мод досчитывает остальное мгновенно.
- **Кнопка не сразу:** «Кнопка: через 3 с». Короткие руки досчитаются раньше, чем она появится.

Кнопка появляется справа от сыгранных карт, пока идёт подсчёт, и исчезает, когда он закончен.

## Установка

1. Нужны [Lovely](https://github.com/ethangreen-dev/lovely-injector) и
   [Steamodded](https://github.com/Steamodded/smods) в `%APPDATA%\Balatro\Mods`.
2. На этой странице: **Code → Download ZIP**.
3. Распакуйте папку из архива в `%APPDATA%\Balatro\Mods`, рядом с папкой Steamodded. Внутри
   должен лежать `FastScore.lua`, например `%APPDATA%\Balatro\Mods\balatro-fast-score-main\FastScore.lua`.
4. Запустите игру. Мод появится в списке **Моды**.

Проверено: Balatro 1.0.1o, Lovely 0.9.0, Steamodded 26.1002.0. Работает вместе с
[Balatro Duo](https://github.com/dobrodeetel/balatro-duo) (каждый игрок пропускает свои руки сам).

## Как это проверено

Тестовый мод играл одни и те же 8 рук на одном сиде с тяжёлой колодой (сталь, стекло, золото,
счастливые карты, красные и золотые печати, полихром) и 22 джокерами (DNA, Baron, Mime,
Hanging Chad, Sock and Buskin, Business Card, Golden Ticket, Bloodstone, Hiker, Midas Mask,
Vampire, Blueprint, Brainstorm, Lucky Cat, Glass Joker…). После каждой руки он записывал счёт,
деньги, все карты колоды, состояние каждого джокера и состояние генератора случайных чисел.
С пропуском и без пропуска всё совпало. Рука считалась 48–75 секунд без мода и около 6 секунд
с пропуском, вместе с раздачей новых карт.

## Лицензия

MIT, см. [LICENSE](LICENSE).

---

# Fast Score

A [Balatro](https://www.playbalatro.com/) mod that skips the long hand-scoring animation
without changing anything in the game.

## What it does

A hand full of Steel cards, Red Seals, Polychrome and jokers can take a minute or more to
score. Fast Score adds a **Skip** button: press it and the scoring is done at once. It can
also skip on its own, always or after a few seconds (watch for a bit, then cut it short).

**A skip loses nothing.** The mod does not throw any scoring step away; it runs all of them
to the end as fast as the computer can. Money from jokers and Gold Seals, DNA's card copy,
retriggers, broken Glass cards and growing jokers (Ride the Bus, Hiker, Vampire…) all happen
the same way and in the same order. Same score, same money, same deck.

Only a played hand is skipped, while it is being scored. Drawing new cards, the end of the
round and the shop look as usual.

**In a Balatro Duo co-op run** a skipped hand still takes at least 1 second from Play. That
gives your partner's "I'm playing a hand too" message time to arrive, so the round does not
end without their points.

## Settings

Steamodded → **Mods → Fast Score → Config**:

| Setting | Choices | Default |
|---|---|---|
| Skip button | Off / Right away / after 1, 2, 3, 5, 10 s | Right away |
| Skip on its own | Never / Always / after 2, 3, 5, 10, 20, 30 s | Never |
| No sounds while skipping | on / off | on |

The button shows up to the right of the played cards while a hand is being scored and goes away when it is done.

## Install

1. You need [Lovely](https://github.com/ethangreen-dev/lovely-injector) and
   [Steamodded](https://github.com/Steamodded/smods) in `%APPDATA%\Balatro\Mods`.
2. On this page: **Code → Download ZIP**.
3. Unpack the folder from the archive into `%APPDATA%\Balatro\Mods`, next to Steamodded. It must
   hold `FastScore.lua`, e.g. `%APPDATA%\Balatro\Mods\balatro-fast-score-main\FastScore.lua`.
4. Start the game. The mod shows up under **Mods**.

Tested with Balatro 1.0.1o, Lovely 0.9.0, Steamodded 26.1002.0. Works together with
[Balatro Duo](https://github.com/dobrodeetel/balatro-duo) (each player skips their own hands).

## How it was tested

A test mod played the same 8 hands on the same seed with a heavy deck (Steel, Glass, Gold and
Lucky cards, Red and Gold Seals, Polychrome) and 22 jokers (DNA, Baron, Mime, Hanging Chad, Sock
and Buskin, Business Card, Golden Ticket, Bloodstone, Hiker, Midas Mask, Vampire, Blueprint,
Brainstorm, Lucky Cat, Glass Joker…). After each hand it logged the score, money, every card in
the deck, every joker's state and the random number generator's state. With and without the
skip they were identical. A hand took 48–75 seconds to score without the mod and about 6
seconds with the skip, including drawing new cards.

## License

MIT, see [LICENSE](LICENSE).
