import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: root
    visible: true
    width: 420
    height: 750
    title: "Twistar"

    property bool bbmStatusEnabled: true

    // =========================================================================
    // MOCK BACKEND (Simulates your original C++ 'app' & 'qdpm' objects)
    // =========================================================================
    QtObject {
        id: mockApp

        function startXML(query, mode) {
            console.log("Searching for:", query)
            myindicator.running = true
            searchTimer.restart()
        }

        function updatePersonalMessage(msg) {
            console.log("BBM Status Updated:", msg)
        }

        function launchBrowser(url) {
            console.log("Opening URL:", url)
            Qt.openUrlExternally(url)
        }

        function inviteUserToDownloadViaBBM() {
            console.log("Invite BBM Download triggered")
        }

        function displayXML(xml) {
            songModel.clear()
            songModel.append({
                type: "notfound",
                title: "",
                artist: "",
                icon: "",
                url: ""
            })
//            songModel.append({ type: "record", title: "小幸運 (A Little Happiness)", artist: "Hebe Tien", icon: "images/audio.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "演員 (Actor)", artist: "Joker Xue", icon: "images/audio.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "不為誰而作的歌 (Twilight)", artist: "JJ Lin", icon: "images/5nd.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "默 (Silent)", artist: "Na Ying", icon: "images/9sky.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "當你老了 (When You Are Old)", artist: "Karen Mok", icon: "images/5nd.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "理想三旬 (Ideal for Three Decades)", artist: "Chen Hongyu", icon: "images/xiami.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "陪你度過漫長歲月", artist: "Eason Chan", icon: "images/xiami.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "來自天堂的魔鬼 (Away)", artist: "G.E.M.", icon: "images/xiami.png", url: "https://example.com" })
//            songModel.append({ type: "record", title: "不將就", artist: "Li Ronghao", icon: "images/xiami.png", url: "https://example.com" })
//	      songModel.append({ type: "record", title: "寵愛", artist: "TFBOYS", icon: "images/audio.png", url: "https://example.com" })
        }
    }

    Timer {
        id: searchTimer
        interval: 800
        onTriggered: {
            myindicator.running = false
            songModel.clear()
            songModel.append({ type: "record", title: "Midnight City", artist: "M83", icon: "images/audio.png", url: "https://example.com" })
            songModel.append({ type: "record", title: "Get Lucky", artist: "Daft Punk", icon: "images/audio.png", url: "https://example.com" })
            songModel.append({ type: "record", title: "Radioactive", artist: "Imagine Dragons", icon: "images/audio.png", url: "https://example.com" })
        }
    }

    ListModel {
        id: songModel
        ListElement { type: "loading"; title: ""; artist: ""; icon: ""; url: "" }
    }

    // =========================================================================
    // TOP APPLICATION MENU
    // =========================================================================
    menuBar: MenuBar {
        Menu {
            title: qsTr("Menu")
            Action {
                text: qsTr("Help")
                onTriggered: stack.push(helppage)
            }
            Action {
                text: qsTr("Settings")
                onTriggered: stack.push(settingspage)
            }
            Action {
                text: qsTr("About")
                icon.source: "images/about.png"
                onTriggered: stack.push(aboutpage)
            }
        }
    }

    // =========================================================================
    // NAVIGATION STACK
    // =========================================================================
    StackView {
        id: stack
        anchors.fill: parent
        initialItem: mainPage
    }

    // =========================================================================
    // 1. MAIN PAGE
    // =========================================================================
    Component {
        id: mainPage
        Page {
            id: page

            background: Image {
                source: "images/background.png"
                fillMode: Image.PreserveAspectCrop
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 10

                // Search Bar Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    TextField {
                        id: mysearchstr
                        Layout.fillWidth: true
                        placeholderText: qsTr("Please enter song name")
                        onAccepted: {
                            if (text !== "") {
                                mockApp.startXML(text, 0)
                            }
                        }
                    }

                    Button {
                        id: mysearchbutton
                        text: qsTr("Find")
                        icon.source: "images/find.png"
                        enabled: mysearchstr.text !== ""
                        onClicked: mockApp.startXML(mysearchstr.text, 0)
                    }
                }

                // Ad Banner & BusyIndicator Row
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 54

                    Rectangle {
                        anchors.centerIn: parent
                        width: 320
                        height: 50
                        color: "black"
                        border.color: "white"
                        border.width: 2

                        Image {
                            id: adImage
                            anchors.fill: parent
                            anchors.margins: 2
                            source: "images/ad.png"
                            fillMode: Image.PreserveAspectFit
                        }

                        Label {
                            anchors.centerIn: parent
                            text: "Ad Banner Placeholder (320x50)"
                            color: "white"
                            font.pixelSize: 12
                            visible: adImage.status !== Image.Ready
                        }
                    }

                    BusyIndicator {
                        id: myindicator
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 36
                        height: 36
                        running: false
                    }
                }

                // Song Results List
                ListView {
                    id: mylistview
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 4
                    model: songModel

                    delegate: ItemDelegate {
                        width: mylistview.width
                        height: model.type === "record" ? 64 : 44

                        background: Rectangle {
                            color: parent.down ? "#44ffffff" : "#22000000"
                            radius: 4
                        }

                        contentItem: RowLayout {
                            spacing: 10

                            Label {
                                visible: model.type !== "record"
                                Layout.fillWidth: true
                                font.bold: true
                                color: "white"
                                text: {
                                    if (model.type === "loading") return qsTr("Contacting server...")
                                    if (model.type === "failed") return qsTr("No result found")
                                    if (model.type === "notfound") return qsTr("Search history cleared")
                                    return ""
                                }
                            }

                            Image {
                                visible: model.type === "record"
                                Layout.preferredWidth: 48
                                Layout.preferredHeight: 48
                                source: model.icon
                                fillMode: Image.PreserveAspectFit
                            }

                            ColumnLayout {
                                visible: model.type === "record"
                                Layout.fillWidth: true
                                spacing: 2

                                Label {
                                    text: model.title
                                    font.bold: true
                                    color: "white"
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Label {
                                    text: model.artist
                                    color: "#cccccc"
                                    font.pixelSize: 12
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            Label {
                                visible: model.type === "record"
                                text: qsTr("Online")
                                color: "#88ff88"
                                font.pixelSize: 12
                            }
                        }

                        onClicked: {
                            if (model.type === "record") {
                                var listening = qsTr("Listening on Twistar: ") + model.title
                                if (root.bbmStatusEnabled) {
                                    mockApp.updatePersonalMessage(listening)
                                }
                                mockApp.launchBrowser(model.url)
                            }
                        }
                    }
                }
            }

            // Bottom Action Bar
            footer: ToolBar {
                RowLayout {
                    anchors.fill: parent
                    spacing: 4

                    ToolButton {
                        text: qsTr("Billboard")
                        icon.source: "images/billboard.png"
                        onClicked: mockApp.startXML("", 0)
                    }
                    ToolButton {
                        text: qsTr("Top")
                        icon.source: "images/top.png"
onClicked: mylistview.positionViewAtBeginning()
}
ToolButton {
text: qsTr("Bottom")
icon.source: "images/bottom.png"
onClicked: mylistview.positionViewAtEnd()
}
Item { Layout.fillWidth: true }
ToolButton {
text: "⋮"
onClicked: overflowMenu.open()
Menu {
id: overflowMenu
y: -height
MenuItem {
text: qsTr("Invite BBM Download")
icon.source: "images/bbm.png"
onTriggered: mockApp.inviteUserToDownloadViaBBM()
}
MenuItem {
text: qsTr("Contact Us")
onTriggered: Qt.openUrlExternally("mailto:automechtic@hotmail.com")
}
MenuItem {
text: qsTr("Clear History")
onTriggered: mockApp.displayXML("")
}
}
}
}
}
Component.onCompleted: {
mockApp.startXML("", 0)
}
}
}
// =========================================================================
// 2. ABOUT PAGE
// =========================================================================
Component {
id: aboutpage
Page {
header: ToolBar {
RowLayout {
anchors.fill: parent
ToolButton {
text: qsTr("← Back")
onClicked: stack.pop()
}
Label {
text: qsTr("About")
font.bold: true
Layout.fillWidth: true
}
}
}
ColumnLayout {
anchors.fill: parent
anchors.margins: 16
spacing: 12
Label {
text: qsTr("Twistar v1.0.0.3")
font.bold: true
font.pixelSize: 18
}
Label {
Layout.fillWidth: true
wrapMode: Text.WordWrap
text: qsTr("This software is developed, tested and distributed by developer Automechtic.  Automechtic reserves the rights to main application icon, source code and search algorithm contained herein.  2013 All rights reserved.  This software uses a unique search algorithm to locate digital contents on the world wide web.  It does not imply ownership of contents it links to, neither does it own, facilitate or endorse their contents.  For application support, please contact us.")
}
Item { Layout.fillHeight: true }
}
}
}
// =========================================================================
// 3. HELP PAGE
// =========================================================================
Component {
id: helppage
Page {
header: ToolBar {
RowLayout {
anchors.fill: parent
ToolButton {
text: qsTr("← Back")
onClicked: stack.pop()
}
Label {
text: qsTr("Help")
font.bold: true
Layout.fillWidth: true
}
}
}
ColumnLayout {
anchors.fill: parent
anchors.margins: 16
spacing: 12
Label {
Layout.fillWidth: true
wrapMode: Text.WordWrap
text: qsTr("Twistar uses a unique search algorithm to locate songs available on the world wide web.")
}
Label {
Layout.fillWidth: true
wrapMode: Text.WordWrap
text: qsTr("To start searching for your favorite songs, simply enter song name in the text box on top and press ENTER on your keyboard or press the magnifying glass button to the right.")
}
Label {
Layout.fillWidth: true
wrapMode: Text.WordWrap
text: qsTr("To help you navigate through the song list on phones with physical keyboard, use 't' button to move to top of the list, 'b' to bottom of the list, 'p' to move back by one song and 'n' to move forward by one.")
}
Item { Layout.fillHeight: true }
}
}
}
// =========================================================================
// 4. SETTINGS PAGE
// =========================================================================
Component {
id: settingspage
Page {
header: ToolBar {
RowLayout {
anchors.fill: parent
ToolButton {
text: qsTr("Cancel")
onClicked: stack.pop()
}
Label {
text: qsTr("Settings")
font.bold: true
horizontalAlignment: Text.AlignHCenter
Layout.fillWidth: true
}
ToolButton {
text: qsTr("Save")
onClicked: {
root.bbmStatusEnabled = mytogglebutton.checked
stack.pop()
}
}
}
}
ColumnLayout {
anchors.fill: parent
anchors.margins: 16
RowLayout {
Layout.fillWidth: true
Label {
text: qsTr("Display song on BBM status?")
Layout.fillWidth: true
}
Switch {
id: mytogglebutton
checked: root.bbmStatusEnabled
}
}
Item { Layout.fillHeight: true }
}
}
}
}
