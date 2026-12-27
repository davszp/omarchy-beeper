import Quickshell
import Quickshell.Io
import "plugin" as Plugin

ShellRoot {
  Plugin.Service { id: service }

  IpcHandler {
    target: "test"
    function open(name: string): string {
      for (var id in service.chats) if (service.chats[id].name === name) return service.open(id)
      return "no such chat"
    }
    function state(): string {
      var last = {}
      for (var id in service.chats) { var m = service.chats[id].messages; last[service.chats[id].name] = m.length ? (m[m.length - 1].mine ? "me:" : "") + m[m.length - 1].text : "" }
      return JSON.stringify({ on: service.enabled, current: service.chat ? service.chat.name : "", focus: service.field.activeFocus, text: service.field.text,
        waited: service.waited, sendKeys: service.sendKeys, waiting: service.waiting, notice: service.notice, shown: service.shown, last: last })
    }
  }
}
