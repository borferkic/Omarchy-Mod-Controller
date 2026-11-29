import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "omc.mod-controller"
  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  readonly property string tool: Qt.resolvedUrl("bin/omc").toString().replace("file://", "")
  property var mods: []
  property string checked: ""
  property bool popupOpen: false
  property var collapsed: ({})
  readonly property var pending: mods.filter(m => m.state !== "ok")
  readonly property var fine: mods.filter(m => m.state === "ok")
  readonly property bool broken: mods.some(m => m.state === "broken")

  function close() { popupOpen = false }
  function refresh() { check.running = true }
  function toggle(category) {
    const next = Object.assign({}, collapsed)
    next[category] = !next[category]
    collapsed = next
  }
  // In a terminal: restore may ask for the password, and update restarts the shell.
  function inTerminal(command) {
    close()
    Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", command])
  }

  Process {
    id: check
    command: [root.tool, "status"]
    stdout: StdioCollector {
      onStreamFinished: {
        try {
          const result = JSON.parse(text)
          root.mods = result.mods
          root.checked = result.checked
        } catch (e) { console.warn("mod-controller: bad status output") }
      }
    }
  }
  Timer { interval: 3600000; running: true; repeat: true; triggeredOnStart: true; onTriggered: root.refresh() }

  // Picks up what the terminal actions and the post-update hook write.
  FileView {
    path: Quickshell.env("HOME") + "/.cache/omarchy-mod-controller/status.json"
    watchChanges: true
    onFileChanged: reload()
    onLoaded: {
      try {
        const result = JSON.parse(text())
        root.mods = result.mods
        root.checked = result.checked
      } catch (e) {}
    }
  }

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\ue900" // the Omarchy mark
    fontFamily: "omarchy"
    tooltipText: root.pending.length ? "Mod Controller: " + root.pending.length + " pendiente(s)" : "Mod Controller: todo al día"
    onPressed: function(mouseButton) {
      root.popupOpen = !root.popupOpen
      if (root.popupOpen) root.refresh()
    }

    Rectangle {
      visible: root.pending.length > 0
      anchors { right: parent.right; top: parent.top; topMargin: Style.space(3) }
      width: Style.space(6)
      height: width
      radius: width / 2
      color: root.broken ? "#ff4d4d" : "#ffcc33"
    }
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: Commons.Color.popups.text
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    wrapMode: Text.WordWrap
  }

  PopupCard {
    id: popup
    anchorItem: root
    bar: root.bar
    owner: root
    open: root.popupOpen
    contentWidth: popup.fittedContentWidth(Style.space(400))
    contentHeight: popup.fittedContentHeight(column.implicitHeight)

    Column {
      id: column
      width: parent.width
      spacing: Style.space(10)

      Item {
        width: parent.width
        height: titles.implicitHeight
        Column {
          id: titles
          anchors { left: parent.left; right: refreshButton.left; verticalCenter: parent.verticalCenter }
          Label { text: "MOD CONTROLLER"; font.bold: true; font.pixelSize: Style.font.subtitle }
          Label { width: parent.width; text: check.running ? "Revisando..." : "Revisado " + root.checked + " · " + root.pending.length + " pendiente(s)"; opacity: 0.6 }
        }
        Button {
          id: refreshButton
          anchors { right: parent.right; verticalCenter: parent.verticalCenter }
          text: "󰑐"
          bordered: true
          onClicked: root.refresh()
        }
      }

      PanelSeparator { strength: 0.25 }

      Label { visible: root.pending.length > 0; text: "REQUIEREN ATENCIÓN"; font.bold: true; color: root.broken ? "#ff4d4d" : "#ffcc33" }
      Repeater {
        model: root.pending
        Item {
          id: entry
          required property var modelData
          width: column.width
          height: Math.max(info.implicitHeight, fix.implicitHeight)
          Column {
            id: info
            anchors { left: parent.left; right: fix.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
            spacing: Style.space(4)
            Label { width: parent.width; text: (entry.modelData.state === "broken" ? "✖  " : "▲  ") + entry.modelData.category + ": " + entry.modelData.name }
            Label { width: parent.width; leftPadding: Style.space(20); text: entry.modelData.detail; opacity: 0.6 }
          }
          Row {
            id: fix
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: Style.space(8)
            Button {
              visible: entry.modelData.actions.indexOf("restore") >= 0
              text: "Reparar"
              bordered: true
              onClicked: root.inTerminal(Util.shellQuote(root.tool) + " restore " + Util.shellQuote(entry.modelData.id))
            }
            // Nothing automatic for this one: hand it to Claude.
            Button {
              visible: entry.modelData.actions.length === 0
              text: "Agente"
              bordered: true
              onClicked: root.inTerminal("claude " + Util.shellQuote("Arregla mi mod '" + entry.modelData.category + ": " + entry.modelData.name + "' (id " + entry.modelData.id + "). Estado: " + entry.modelData.detail + ". Lista: ~/.config/omarchy-mod-controller/mods.json. Motor: " + root.tool))
            }
          }
        }
      }

      Label {
        visible: root.mods.length === 0
        width: parent.width
        text: "Todavía no hay mods en la lista. Pide a tu agente que siga AGENTS.md."
      }

      PanelSeparator { visible: root.pending.length > 0; strength: 0.25 }

      Repeater {
        model: root.mods.map(m => m.category).filter((c, i, all) => all.indexOf(c) === i)
        Column {
          id: group
          required property string modelData
          width: column.width
          spacing: Style.space(5)
          // An "attention" mod still works; only a "broken" one is inactive.
          readonly property var all: root.mods.filter(m => m.category === modelData)
          readonly property int active: all.filter(m => m.state !== "broken").length
          Item {
            width: group.width
            height: title.implicitHeight
            Label { id: title; text: (root.collapsed[group.modelData] ? "▸  " : "▾  ") + group.modelData.toUpperCase(); font.bold: true; color: Commons.Color.accent }
            Label { anchors.right: parent.right; text: group.active + "/" + group.all.length + " activos"; opacity: 0.6 }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: root.toggle(group.modelData)
            }
          }
          Repeater {
            model: root.fine.filter(m => m.category === group.modelData)
            Item {
              id: line
              required property var modelData
              visible: !root.collapsed[group.modelData]
              width: group.width
              height: name.implicitHeight
              Label { id: dot; text: "●"; color: Commons.Color.accent }
              Label { id: name; x: Style.space(20); text: line.modelData.name }
              Label { anchors.right: parent.right; text: line.modelData.detail; opacity: 0.6 }
            }
          }
        }
      }

      PanelSeparator { strength: 0.25 }

      Item {
        width: parent.width
        height: restoreButton.implicitHeight
        Button { text: "Revisar ahora"; bordered: true; onClicked: root.refresh() }
        Button {
          id: restoreButton
          anchors.right: parent.right
          text: "Reparar todo"
          bordered: true
          onClicked: root.inTerminal(Util.shellQuote(root.tool) + " restore")
        }
      }
    }
  }
}
