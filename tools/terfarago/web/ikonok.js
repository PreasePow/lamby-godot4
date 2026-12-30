// Térfaragó: egyszerű vonalas ikonok, 24x24-es rácson. A hangszerekét a színpad is ezekből rajzolja.
const IKON = {
  szax: 'M4 4h3l1.5 1.5V15.5a4 4 0 0 0 8 0V12M16.5 12l4-2.5M16.5 12l-3.5-1.5M8.5 8.5h2M8.5 11.5h2M8.5 14.5h2',
  trombita: 'M3 12h12M15 12c2.5 0 4-1.5 5.5-4v8c-1.5-2.5-3-4-5.5-4M6 12v2.5a2 2 0 0 0 2 2h3.5a2 2 0 0 0 2-2V12M8 8.5V12M10 8.5V12M12 8.5V12',
  klarinet: 'M5 3l2 2 11.5 11.5M18.5 16.5l2.5 1-3.5 3.5-1-2.5zM8.5 9.5l1.5-1.5M11.5 12.5l1.5-1.5M14.5 15.5l1.5-1.5M7 5L5.5 6.5 16.5 18.5',
  harsona: 'M3 9h13c2.5 0 3.5-1.5 5-4v8c-1.5-2.5-2.5-4-5-4M3 9v6h11a0 0 0 0 0 0 0v-3M8 9v6',
  tuba: 'M15 3h6l-1.5 3.5H16.5zM18 6.5V15a5 5 0 0 1-10 0V9.5a3 3 0 0 1 6 0V15M8 12H4.5M11 9.5v5M4.5 10.5v3',
  kfag: 'M14 2l1.5.4L11 21l-3-.7L12.5 2zM8.5 9L5 7.5 4.5 9M10.5 11l1.8.4M9.8 14l1.8.4M13 6.5l1.5.4',
  bogo: 'M12 2v8M10 3h4M12 10c-2.5 0-4 1.2-4 3 0 1.2.8 1.5.8 2.3 0 1-1.8 1.2-1.8 3.2 0 2 2 3 5 3s5-1 5-3c0-2-1.8-2.2-1.8-3.2 0-.8.8-1.1.8-2.3 0-1.8-1.5-3-4-3zM12 13v6M10 18.5h4',
  hegedu: 'M12 2v7M12 9c-2 0-3.2 1-3.2 2.5 0 1 .7 1.3.7 2 0 .8-1.5 1.2-1.5 2.9 0 1.8 1.7 2.6 4 2.6s4-.8 4-2.6c0-1.7-1.5-2.1-1.5-2.9 0-.7.7-1 .7-2C15.2 10 14 9 12 9zM12 12v5M20 4L15 21',
  zongora: 'M3 6h18v12H3zM8 6v7M12 6v7M16 6v7M3 13h18M8 13v5M12 13v5M16 13v5',
  marimba: 'M3 6h3v13H3zM8 7h3v10H8zM13 8h3v8h-3zM18 9h3v6h-3zM6.5 3l4 3M17 4l-3 2.5',
  sepru: 'M4 13c0-1.7 3.6-3 8-3s8 1.3 8 3v5c0 1.7-3.6 3-8 3s-8-1.3-8-3zM4 13c0 1.7 3.6 3 8 3s8-1.3 8-3M14 12L20 4M20 4l-2.5-1.5M20 4l1.5 2.5M20 4l.8-1.8',
  utos: 'M5 8h15c-1 3-3 4-5 4l1 4h2v2.5H7V16h2l1-4C7 12 5.5 10.5 5 8zM3 3l6 3M9 4.5L8 7',
  cint: 'M3 9c0-1 4-2 9-2s9 1 9 2-4 1.5-9 1.5S3 10 3 9zM12 7V5M12 10.5V21M8 21h8',
  enek: 'M4 14c0-1 3.6-1.8 8-1.8s8 .8 8 1.8-3.6 1.5-8 1.5S4 15 4 14zM12 15.5V21M9 21h6M7 8.5c1.5-1.5 1.5-3 0-4.5M12 8.5c1.5-1.5 1.5-3 0-4.5M17 8.5c1.5-1.5 1.5-3 0-4.5',
  ora: 'M12 3a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM12 6v4l2.5 1.5M12 17v4M10 21h4',
  sajat: 'M9 18V5l10-2v13M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0zM19 16a3 3 0 1 1-6 0 3 3 0 0 1 6 0z',
  mikrofon: 'M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM6 11a6 6 0 0 0 12 0M12 17v4M9 21h6',
  gitar: 'M21 3l-7.5 7.5M19 2l3 3M14.5 9.5c-1.5-1.4-3.8-1-4.8.6-.7 1-1.7.8-3 1.5-2.7 1.5-3.3 5-1.1 7.2s5.7 1.6 7.2-1.1c.7-1.3.5-2.3 1.5-3 1.6-1 1.6-3.8.2-5.2zM8.5 16.5l1.5 1.5',
  basszus: 'M22 3L12.5 12.5M20 2l3 3M17 5l2 2M13 11c-2-1-4.5 0-5 2.2s-3.5 1-4.5 3.5 1.2 5.3 4 4.3 1.5-3.3 3.7-4.3 3.3-3.7 1.8-5.7z',
  dobszett: 'M7 13.5V19c0 1 2.2 1.8 5 1.8s5-.8 5-1.8v-5.5M7 13.5c0 1 2.2 1.8 5 1.8s5-.8 5-1.8-2.2-1.8-5-1.8-5 .8-5 1.8zM1.5 7.5h6M4.5 7.5V20M16.5 6h6M19.5 6v14M9 7h6v2.5H9z',
  szinti: 'M2 8h20v10H2zM6 8v6M10 8v6M14 8v6M18 8v6M5 5h4M13 5h.5M17 5h.5',
  fuvola: 'M3 18.5L19.5 4.5l1.5 1.7L4.5 20.5zM9.5 14.8l.6.7M12.5 12.2l.6.7M15.5 9.7l.6.7',
  harfa: 'M6 21c-1.5-8 .5-15 5-18 .8 4 5.5 5 8.5 3-.5 6.5-5 12.5-13.5 15zM9 9v9.5M12 8.5v8M15 9v5.5',
  harmonika: 'M3 5h4v14H3zM17 5h4v14h-4zM7 6.5l2.5-1L12 6.5l2.5-1 2.5 1M7 17.5l2.5 1 2.5-1 2.5 1 2.5-1M9.5 5.5v13M12 6.5v11M14.5 5.5v13',
  csengo: 'M5.5 17c1.8-1.5 2-3.5 2-6a4.5 4.5 0 0 1 9 0c0 2.5.2 4.5 2 6zM10 20a2 2 0 0 0 4 0M12 6.5V4',
  madar: 'M3 18c5.5 1.2 11.5-1 12.5-7.5a3.5 3.5 0 0 1 6-1.5l-3 1.2C18 16.5 13 20.5 7 20M18 8.5v.2M8.5 15c2.2 0 4-1 5-3',
  effekt: 'M2 12h3l2-6 3 12 3-9 2 5 1.5-2H22',
  ismeretlen: 'M9 9a3 3 0 1 1 4.2 2.8c-.9.4-1.2 1-1.2 2.2M12 17.5v.3M12 2.5a9.5 9.5 0 1 0 0 19 9.5 9.5 0 0 0 0-19z',
  // Mozgásfajták
  all: 'M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 11a1 1 0 1 0 0 2 1 1 0 0 0 0-2z',
  kor: 'M19.5 9A8 8 0 1 0 20 12M20 4v5h-5',
  leng: 'M4 15a9 9 0 0 1 16 0M4 15l-.5-4M4 15l4-1M20 15l.5-4M20 15l-4-1',
  pont: 'M5 18a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3zM11 8a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3zM19 16a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3zM6 15.2l4-7M12.3 7.5l5.4 6',
  rajz: 'M4 18c2-6 4-1 6-6s4-3 5 0 3 1 5-5M17 4l3.5 3',
  tobb: 'M6 8.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM18 8.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM12 20.5a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5zM12 9.5v2.5M8.5 13.5l1.7-1M15.5 13.5l-1.7-1',
  kuld: 'M21 3L10 14M21 3l-7 18-4-7-7-4z', nyit: 'M3 7V5h6l2 2h8v3M3 7v12h15l3-9H6l-3 9', masol: 'M8 8h12v12H8zM4 16V4h12',
  szed: "M12 20V13M12 13C12 8 5 9 5 4M12 13c0-5 7-4 7-9M12 13V4M2.5 6.5L5 4l2.5 2.5M9.5 6.5L12 4l2.5 2.5M16.5 6.5L19 4l2.5 2.5",
  buborek: "M12 3a9 9 0 1 0 0 18a9 9 0 0 0 0-18M3 12c0 1.7 4 3 9 3s9-1.3 9-3M12 3c2.5 2.5 3.5 5.5 3.5 9s-1 6.5-3.5 9",
  gyur: 'M4 4h3.5L12 11l4.5-7H20M12 11v9M8.5 16.5L12 20l3.5-3.5', fel: 'M12 19V5M6 11l6-6 6 6', le: 'M12 5v14M6 13l6 6 6-6',
  ceruza: 'M4 20l1-4L16 5l3 3L8 19zM14 7l3 3',
  csapat: 'M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM2.5 20c0-3.8 2.8-6 6.5-6s6.5 2.2 6.5 6M16 4.3a3.5 3.5 0 0 1 0 6.4M18 14.3c2.2.8 3.5 2.7 3.5 5.7',
  szet: 'M9 12H3M6 9l-3 3 3 3M15 12h6M18 9l3 3-3 3M12 4v16',
  kob: 'M4 8c3-4 6 2 3 5s2 6 5 3 1-9 5-9 5 5 1 7',
  // Eszközök
  kez: 'M8 12V6a1.5 1.5 0 0 1 3 0v5M11 10.5V4.5a1.5 1.5 0 0 1 3 0V11M14 10.5V6a1.5 1.5 0 0 1 3 0v8c0 4-2 6.5-5.5 6.5S7 18.5 5 15l-1-2a1.5 1.5 0 0 1 2.5-1.5L8 13.5',
  kijelol: 'M5 19h6M7 15l8-11 5 3.5-8 11H8.5L7 17zM12 8l5 3.5',
  radir: 'M9 19h11M4 14l8-9 7 6-7 8H8z',
  play: 'M7 4l13 8-13 8z', szunet: 'M7 4h3.5v16H7zM13.5 4H17v16h-3.5z', elore: 'M6 5v14M19 5L9 12l10 7z',
  vissza: 'M9 5L4 10l5 5M4 10h10a6 6 0 0 1 0 12h-3', ujra: 'M15 5l5 5-5 5M20 10H10a6 6 0 0 0 0 12h3',
  nema: 'M4 9v6h4l5 4V5L8 9zM16.5 9.5l5 5M21.5 9.5l-5 5', hang: 'M4 9v6h4l5 4V5L8 9zM16.5 9a4 4 0 0 1 0 6M19 6.5a8 8 0 0 1 0 11',
  szolo: 'M4 15v-3a8 8 0 0 1 16 0v3M4 14.5h3.5V20H5.5A1.5 1.5 0 0 1 4 18.5zM20 14.5h-3.5V20h2a1.5 1.5 0 0 0 1.5-1.5z',
  claude: 'M12 3.5v6M12 14.5v6M3.5 12h6M14.5 12h6M6 6l4 4M14 14l4 4M18 6l-4 4M10 14l-4 4',
  otlet: 'M9 18h6M10 21h4M12 3a6.5 6.5 0 0 0-4 11.6c.8.7 1 1.4 1 2.4h6c0-1 .2-1.7 1-2.4A6.5 6.5 0 0 0 12 3z',
  ment: 'M12 3v11M7.5 10l4.5 4.5L16.5 10M4 17v4h16v-4', menu: 'M4 6h16M4 12h16M4 18h16', plusz: 'M12 5v14M5 12h14', bezar: 'M6 6l12 12M18 6L6 18',
  ollo: 'M12 3v18M7 8l-3 4 3 4M17 8l3 4-3 4', hurok: 'M17 3l4 4-4 4M21 7H7a4 4 0 0 0-4 4M7 21l-4-4 4-4M3 17h14a4 4 0 0 0 4-4', sorok: 'M4 5h16M4 10h16M4 15h16M4 20h16', kuka: 'M4 7h16M9 7V4h6v3M6 7l1 14h10l1-14', kerdes: 'M9 9a3 3 0 1 1 4 2.8c-.8.4-1 1-1 2.2M12 18v.5'
};
const ikon = (n, m = 22) => `<svg viewBox="0 0 24 24" width="${m}" height="${m}" fill="none" stroke="currentColor" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${IKON[n]}"/></svg>`;

// Amit képnek lehet választani, és milyen szavakból ismeri fel egy fájl nevében.
const HANGSZEREK = [
  ['mikrofon', 'Ének', /vocal|\bvoc|ének|enek\b|voice|\bvox|acapella|a cappella|singer|karaoke/i], ['bogo', 'Nagybőgő', /double ?bass|contrabass|nagyb[oő]g|upright/i], ['kfag', 'Fagott', /bassoon|fagott/i], ['basszus', 'Basszusgitár', /bass|basszus/i],
  ['sepru', 'Seprűs dob', /brush|sepr[uű]/i], ['dobszett', 'Dob', /drum|\bdob|beat|percus|ütő/i], ['gitar', 'Gitár', /guitar|gitár|gitar|\bgtr|ukulele|banjo/i], ['szinti', 'Szintetizátor', /synth|szinti|szintet|\bkeys|\bpad\b|organ|orgona/i], ['zongora', 'Zongora', /piano|zongora/i],
  ['hegedu', 'Vonós', /violin|heged|string|vonós|cello|cselló|viola|brácsa/i], ['szax', 'Szaxofon', /sax|szax/i], ['harsona', 'Harsona', /trombone|harsona/i], ['trombita', 'Trombita', /trumpet|trombit|brass|rézf/i], ['tuba', 'Tuba', /tuba/i], ['klarinet', 'Klarinét', /clarinet|klarinét|klarinet/i],
  ['fuvola', 'Fuvola', /flute|fuvola|furuly|recorder/i], ['harfa', 'Hárfa', /harp|hárfa/i], ['harmonika', 'Harmonika', /accord|harmonik/i], ['marimba', 'Marimba', /marimba|xylo|xilof|vibra/i], ['cint', 'Cintányér', /cymbal|cintány|hi-?hat/i], ['utos', 'Üllő, ütős', /anvil|üllő/i], ['csengo', 'Csengő', /\bbell|cseng|harang/i],
  ['ora', 'Óra', /clock|\bóra/i], ['madar', 'Természet', /bird|madár|nature|természet|\brain|eső/i], ['effekt', 'Effekt, zaj', /\bfx|sfx|effect|effekt|zaj|noise/i], ['sajat', 'Egész zene', /\bmix|master|full|song|zene/i], ['ismeretlen', 'Nem tudom']
];
const felismer = nev => (HANGSZEREK.find(([, , m]) => m?.test(nev)) || ['ismeretlen'])[0];
