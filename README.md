# Fabulous Furry Freakbrothers Voice Pack

667 voice clips to play for yourself or send to say, party, raid or guild chat. Everyone in that chat who has the addon hears the clip. The game's emotes sit in the same menu.

![](screenshots/chat.png)

Built for WoW Forever (interface 16001). No libraries needed.

## Install

Download `FFFVoicePack-<version>.zip` from the [latest release](https://github.com/Craiel/FFFVoicePack/releases/latest), not the "Source code" archives. Unpack it into `World of Warcraft\_forever_\Interface\AddOns` and restart the game. It holds one folder, `FFFVoicePack`, the name the game needs.

## Usage

Click the smiley button at the top right edge of the chat window. The menu opens from it, next to the chat. The addon menu on the minimap and `/vp` open it too. Shift-drag the button to move it; it keeps its place next to the chat. Shift-right-click puts it back at the chat's edge.

**Voice pack tab**

- Pick where a click sends a line: **Me** (only you hear it), **Say**, **Party**, **Raid** or **Guild**. A channel is grey when you are not in a group, raid or guild.
- **Click** a line to send it. **Right-click** stars it as a favourite. Favourites are listed first.
- The play arrow at the end of a line plays it for you only. While a line plays, small sound bars move beside it and its arrow turns into a stop sign. Stop ends the line; a line that came through Say, Party, Raid or Guild stops for everyone there with the addon. (Stopping a Say line for others works only inside instances: the game allows addon messages on Say nowhere else.)
- The pin at the top right keeps the menu open when you click elsewhere; Escape or the chat button still close it.
- The speaker next to it turns the addon off and on. When it is off, nothing plays or is sent, including lines from other players, and the chat button turns grey.
- Shift-drag the menu by its edge or an empty spot to move it; it opens there from then on. Shift-right-click it to have it open next to the chat button again.

**Emotes tab**

- Lists every emote the game has a command for. Commands with no emote behind them in WoW Forever (such as `/wince`, `/quack` or `/forthealliance`) are left out.
- **Click** an emote to perform it. **Right-click** stars it as a favourite.
- A speaker marks the emotes your character speaks. The filter at the top right lists just those. The speakers turn grey while your character cannot speak: in an animal form such as Ghost Wolf, Cat or Bear Form, or while dead.

In both tabs, type in the search box to filter, and press **Enter** to use the top match.

For macros:

```
/vp play 42
/vp say 42
/vp party 42
/vp raid 42
/vp guild 42
/vp emotes
```

## How it works

A clip goes out as a chat line, `#fff042: <text>`. The addon plays any such line it sees in say, yell, party, raid or guild chat.

- At most one clip from chat plays every 2 seconds, and you can send at most one every 2 seconds. A clip you play for yourself plays at once and cuts off the one you played before.
- Nothing is sent while the game blocks addon chat.
- Lines in encounters whose text the game hides from addons are ignored.

## Contributing

Please read [CONTRIBUTING.md](CONTRIBUTING.md) for details on our code of conduct, and the process for submitting pull requests to us.

## License

This project is licensed under the MIT License - see the [LICENSE.md](LICENSE.md) file for details
