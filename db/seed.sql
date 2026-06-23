-- Retrogames v3 seed. Idempotent.
--   • Uses the v3 column set (system, release_year, emulator, rom_path, host_machine).
--   • Every row has non-null emulator AND host_machine.
--   • The Super Mario World (SNES) and Sonic the Hedgehog 2 (Mega Drive) rows are
--     exemplars with ALL fields populated (developer, description, cover_url,
--     emulator, rom_path, host_machine) per the d1-games-schema spec.
--   • Canonical host_machine values to keep filter results clean:
--       "Steam Deck", "PC del salón", "Raspberry Pi 4", "Arcade cabinet".
--   • Trailing UPDATE statements backfill emulator/rom_path/host_machine on any
--     pre-existing rows so re-applying the seed after migration is safe.

INSERT OR IGNORE INTO games (slug, title, system, release_year, genre, developer, description, cover_url, emulator, rom_path, host_machine) VALUES
  ('super-mario-world',      'Super Mario World',           'SNES',         1990, 'Platformer',  'Nintendo EAD',          'Mario''s 16-bit debut on the SNES, introducing Yoshi and Cape Mario.',                    'https://placehold.co/300x400?text=Super+Mario+World', 'Snes9x',          '/roms/snes/super-mario-world.sfc',           'Steam Deck'),
  ('the-legend-of-zelda-a-link-to-the-past', 'The Legend of Zelda: A Link to the Past', 'SNES', 1991, 'Action RPG', 'Nintendo EAD', 'Link travels between the Light and Dark Worlds to rescue Princess Zelda.', 'https://placehold.co/300x400?text=A+Link+to+the+Past', 'Snes9x',          '/roms/snes/zelda-link-to-the-past.sfc',      'Steam Deck'),
  ('chrono-trigger',         'Chrono Trigger',              'SNES',         1995, 'RPG',         'Square',                'Time-traveling JRPG with multiple endings and the Active Time Battle system.',           'https://placehold.co/300x400?text=Chrono+Trigger',    'Snes9x',          '/roms/snes/chrono-trigger.sfc',              'Steam Deck'),
  ('final-fantasy-vi',       'Final Fantasy VI',            'SNES',         1994, 'RPG',         'Square',                'Sprawling 16-bit JRPG with an ensemble cast and an opera scene.',                        'https://placehold.co/300x400?text=Final+Fantasy+VI',  'Snes9x',          '/roms/snes/final-fantasy-vi.sfc',            'PC del salón'),
  ('super-metroid',          'Super Metroid',               'SNES',         1994, 'Metroidvania','Nintendo R&D1',          'Samus returns to Zebes in this atmospheric exploration classic.',                        'https://placehold.co/300x400?text=Super+Metroid',     'Snes9x',          '/roms/snes/super-metroid.sfc',               'Steam Deck'),
  ('sonic-the-hedgehog-2',   'Sonic the Hedgehog 2',        'Mega Drive',   1992, 'Platformer',  'Sonic Team',            'Sonic and Tails team up to stop Dr. Robotnik''s Death Egg.',                              'https://placehold.co/300x400?text=Sonic+2',           'Kega Fusion',     '/roms/megadrive/sonic-the-hedgehog-2.md',    'Steam Deck'),
  ('streets-of-rage-2',      'Streets of Rage 2',           'Mega Drive',   1992, 'Beat ''em up','Sega',                   'Side-scrolling brawler with a legendary Yuzo Koshiro soundtrack.',                       'https://placehold.co/300x400?text=Streets+of+Rage+2', 'Kega Fusion',     '/roms/megadrive/streets-of-rage-2.md',       'Raspberry Pi 4'),
  ('phantasy-star-iv',       'Phantasy Star IV',            'Mega Drive',   1993, 'RPG',         'Sega',                  'The final chapter of the original Phantasy Star saga.',                                  'https://placehold.co/300x400?text=Phantasy+Star+IV',  'Kega Fusion',     '/roms/megadrive/phantasy-star-iv.md',        'Raspberry Pi 4'),
  ('metal-gear-solid',       'Metal Gear Solid',            'PlayStation',  1998, 'Stealth',     'Konami',                'Solid Snake infiltrates Shadow Moses Island to stop a nuclear strike.',                  'https://placehold.co/300x400?text=Metal+Gear+Solid',  'DuckStation',     '/roms/psx/metal-gear-solid.bin',             'PC del salón'),
  ('final-fantasy-vii',      'Final Fantasy VII',           'PlayStation',  1997, 'RPG',         'Square',                'Cloud Strife battles Sephiroth across Gaia in this genre-defining JRPG.',                'https://placehold.co/300x400?text=Final+Fantasy+VII', 'DuckStation',     '/roms/psx/final-fantasy-vii.bin',            'PC del salón'),
  ('castlevania-symphony-of-the-night', 'Castlevania: Symphony of the Night', 'PlayStation', 1997, 'Metroidvania', 'Konami', 'Alucard explores Dracula''s castle in the genre-defining Metroidvania.',           'https://placehold.co/300x400?text=Symphony+of+the+Night', 'DuckStation', '/roms/psx/castlevania-sotn.bin',             'Steam Deck'),
  ('crash-bandicoot',        'Crash Bandicoot',             'PlayStation',  1996, 'Platformer',  'Naughty Dog',           'A marsupial hero races through N. Sanity Beach to save his girlfriend.',                 'https://placehold.co/300x400?text=Crash+Bandicoot',   'DuckStation',     '/roms/psx/crash-bandicoot.bin',              'PC del salón'),
  ('the-legend-of-zelda-ocarina-of-time', 'The Legend of Zelda: Ocarina of Time', 'Nintendo 64', 1998, 'Action RPG', 'Nintendo EAD', 'Link travels through time to defeat Ganondorf using the Ocarina of Time.', 'https://placehold.co/300x400?text=Ocarina+of+Time',   'Mupen64Plus',     '/roms/n64/zelda-ocarina-of-time.z64',        'PC del salón'),
  ('goldeneye-007',          'GoldenEye 007',               'Nintendo 64',  1997, 'FPS',         'Rare',                  'Console FPS that defined split-screen multiplayer for a generation.',                    'https://placehold.co/300x400?text=GoldenEye+007',     'Mupen64Plus',     '/roms/n64/goldeneye-007.z64',                'PC del salón'),
  ('super-mario-64',         'Super Mario 64',              'Nintendo 64',  1996, 'Platformer',  'Nintendo EAD',          'Mario''s first 3D adventure, hunting Power Stars in Princess Peach''s castle.',           'https://placehold.co/300x400?text=Super+Mario+64',    'Mupen64Plus',     '/roms/n64/super-mario-64.z64',               'PC del salón'),
  ('pac-man',                'Pac-Man',                     'Arcade',       1980, 'Maze',        'Namco',                 'Iconic dot-eating maze chase that defined a generation of arcades.',                      'https://placehold.co/300x400?text=Pac-Man',           'MAME',            '/roms/arcade/pacman.zip',                    'Arcade cabinet'),
  ('street-fighter-ii',      'Street Fighter II',           'Arcade',       1991, 'Fighting',    'Capcom',                'The fighting game that launched a thousand tournaments.',                                'https://placehold.co/300x400?text=Street+Fighter+II', 'MAME',            '/roms/arcade/sf2.zip',                       'Arcade cabinet'),
  ('donkey-kong',            'Donkey Kong',                 'Arcade',       1981, 'Platformer',  'Nintendo R&D1',         'Jumpman (later Mario) climbs scaffolding to rescue Pauline from Donkey Kong.',           'https://placehold.co/300x400?text=Donkey+Kong',       'MAME',            '/roms/arcade/dkong.zip',                     'Arcade cabinet'),
  ('tetris',                 'Tetris',                      'Game Boy',     1989, 'Puzzle',      'Bullet-Proof Software', 'The falling-blocks puzzler that made the Game Boy a global hit.',                        'https://placehold.co/300x400?text=Tetris',            'mGBA',            '/roms/gb/tetris.gb',                         'Steam Deck'),
  ('pokemon-red',            'Pokémon Red',                 'Game Boy',     1996, 'RPG',         'Game Freak',            'Catch ''em all in the original Kanto region.',                                            'https://placehold.co/300x400?text=Pokemon+Red',       'mGBA',            '/roms/gb/pokemon-red.gb',                    'Steam Deck'),
  ('the-legend-of-zelda-links-awakening', 'The Legend of Zelda: Link''s Awakening', 'Game Boy', 1993, 'Action RPG', 'Nintendo EAD', 'Link awakens on Koholint Island and seeks to wake the Wind Fish.', 'https://placehold.co/300x400?text=Links+Awakening', 'mGBA',            '/roms/gb/zelda-links-awakening.gb',          'Steam Deck'),
  ('doom',                   'DOOM',                        'MS-DOS',       1993, 'FPS',         'id Software',           'A Space Marine fights demons unleashed from Hell across Mars'' moons.',                  'https://placehold.co/300x400?text=DOOM',              'DOSBox',          '/roms/dos/doom/',                            'PC del salón'),
  ('prince-of-persia',       'Prince of Persia',            'MS-DOS',       1989, 'Platformer',  'Brøderbund',            'Rotoscoped platformer with tight controls and deadly traps.',                            'https://placehold.co/300x400?text=Prince+of+Persia',  'DOSBox',          '/roms/dos/pop/',                             'PC del salón'),
  ('myst',                   'Myst',                        'MS-DOS',       1993, 'Adventure',   'Cyan',                  'Explore a mysterious island and solve atmospheric puzzles.',                              'https://placehold.co/300x400?text=Myst',              'ScummVM',         '/roms/dos/myst/',                            'PC del salón');

-- Backfill: ensure pre-existing rows acquire emulator/rom_path/host_machine values
-- after each migration. INSERT OR IGNORE above leaves the original rows untouched
-- if their slugs already exist; these UPDATEs only write when the target column is
-- currently NULL, so re-applying the seed is safe and never overwrites manual edits.
UPDATE games SET emulator = 'Snes9x',      rom_path = '/roms/snes/super-mario-world.sfc'           WHERE slug = 'super-mario-world'                          AND emulator IS NULL;
UPDATE games SET emulator = 'Snes9x',      rom_path = '/roms/snes/zelda-link-to-the-past.sfc'      WHERE slug = 'the-legend-of-zelda-a-link-to-the-past'     AND emulator IS NULL;
UPDATE games SET emulator = 'Snes9x',      rom_path = '/roms/snes/chrono-trigger.sfc'              WHERE slug = 'chrono-trigger'                             AND emulator IS NULL;
UPDATE games SET emulator = 'Snes9x',      rom_path = '/roms/snes/final-fantasy-vi.sfc'            WHERE slug = 'final-fantasy-vi'                           AND emulator IS NULL;
UPDATE games SET emulator = 'Snes9x',      rom_path = '/roms/snes/super-metroid.sfc'               WHERE slug = 'super-metroid'                              AND emulator IS NULL;
UPDATE games SET emulator = 'Kega Fusion', rom_path = '/roms/megadrive/sonic-the-hedgehog-2.md'    WHERE slug = 'sonic-the-hedgehog-2'                       AND emulator IS NULL;
UPDATE games SET emulator = 'Kega Fusion', rom_path = '/roms/megadrive/streets-of-rage-2.md'       WHERE slug = 'streets-of-rage-2'                          AND emulator IS NULL;
UPDATE games SET emulator = 'Kega Fusion', rom_path = '/roms/megadrive/phantasy-star-iv.md'        WHERE slug = 'phantasy-star-iv'                           AND emulator IS NULL;
UPDATE games SET emulator = 'DuckStation', rom_path = '/roms/psx/metal-gear-solid.bin'             WHERE slug = 'metal-gear-solid'                           AND emulator IS NULL;
UPDATE games SET emulator = 'DuckStation', rom_path = '/roms/psx/final-fantasy-vii.bin'            WHERE slug = 'final-fantasy-vii'                          AND emulator IS NULL;
UPDATE games SET emulator = 'DuckStation', rom_path = '/roms/psx/castlevania-sotn.bin'             WHERE slug = 'castlevania-symphony-of-the-night'          AND emulator IS NULL;
UPDATE games SET emulator = 'DuckStation', rom_path = '/roms/psx/crash-bandicoot.bin'              WHERE slug = 'crash-bandicoot'                            AND emulator IS NULL;
UPDATE games SET emulator = 'Mupen64Plus', rom_path = '/roms/n64/zelda-ocarina-of-time.z64'        WHERE slug = 'the-legend-of-zelda-ocarina-of-time'        AND emulator IS NULL;
UPDATE games SET emulator = 'Mupen64Plus', rom_path = '/roms/n64/goldeneye-007.z64'                WHERE slug = 'goldeneye-007'                              AND emulator IS NULL;
UPDATE games SET emulator = 'Mupen64Plus', rom_path = '/roms/n64/super-mario-64.z64'               WHERE slug = 'super-mario-64'                             AND emulator IS NULL;
UPDATE games SET emulator = 'MAME',        rom_path = '/roms/arcade/pacman.zip'                    WHERE slug = 'pac-man'                                    AND emulator IS NULL;
UPDATE games SET emulator = 'MAME',        rom_path = '/roms/arcade/sf2.zip'                       WHERE slug = 'street-fighter-ii'                          AND emulator IS NULL;
UPDATE games SET emulator = 'MAME',        rom_path = '/roms/arcade/dkong.zip'                     WHERE slug = 'donkey-kong'                                AND emulator IS NULL;
UPDATE games SET emulator = 'mGBA',        rom_path = '/roms/gb/tetris.gb'                         WHERE slug = 'tetris'                                     AND emulator IS NULL;
UPDATE games SET emulator = 'mGBA',        rom_path = '/roms/gb/pokemon-red.gb'                    WHERE slug = 'pokemon-red'                                AND emulator IS NULL;
UPDATE games SET emulator = 'mGBA',        rom_path = '/roms/gb/zelda-links-awakening.gb'          WHERE slug = 'the-legend-of-zelda-links-awakening'        AND emulator IS NULL;
UPDATE games SET emulator = 'DOSBox',      rom_path = '/roms/dos/doom/'                            WHERE slug = 'doom'                                       AND emulator IS NULL;
UPDATE games SET emulator = 'DOSBox',      rom_path = '/roms/dos/pop/'                             WHERE slug = 'prince-of-persia'                           AND emulator IS NULL;
UPDATE games SET emulator = 'ScummVM',     rom_path = '/roms/dos/myst/'                            WHERE slug = 'myst'                                       AND emulator IS NULL;

-- v3: backfill host_machine on rows that still lack it. Re-applying is safe.
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'super-mario-world'                          AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'the-legend-of-zelda-a-link-to-the-past'     AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'chrono-trigger'                             AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'final-fantasy-vi'                           AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'super-metroid'                              AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'sonic-the-hedgehog-2'                       AND host_machine IS NULL;
UPDATE games SET host_machine = 'Raspberry Pi 4' WHERE slug = 'streets-of-rage-2'                          AND host_machine IS NULL;
UPDATE games SET host_machine = 'Raspberry Pi 4' WHERE slug = 'phantasy-star-iv'                           AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'metal-gear-solid'                           AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'final-fantasy-vii'                          AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'castlevania-symphony-of-the-night'          AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'crash-bandicoot'                            AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'the-legend-of-zelda-ocarina-of-time'        AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'goldeneye-007'                              AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'super-mario-64'                             AND host_machine IS NULL;
UPDATE games SET host_machine = 'Arcade cabinet' WHERE slug = 'pac-man'                                    AND host_machine IS NULL;
UPDATE games SET host_machine = 'Arcade cabinet' WHERE slug = 'street-fighter-ii'                          AND host_machine IS NULL;
UPDATE games SET host_machine = 'Arcade cabinet' WHERE slug = 'donkey-kong'                                AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'tetris'                                     AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'pokemon-red'                                AND host_machine IS NULL;
UPDATE games SET host_machine = 'Steam Deck'     WHERE slug = 'the-legend-of-zelda-links-awakening'        AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'doom'                                       AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'prince-of-persia'                           AND host_machine IS NULL;
UPDATE games SET host_machine = 'PC del salón'   WHERE slug = 'myst'                                       AND host_machine IS NULL;
