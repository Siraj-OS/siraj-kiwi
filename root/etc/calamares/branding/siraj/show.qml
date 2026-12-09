import QtQuick 2.15
import calamares.slideshow 1.0

Presentation {
    id: presentation

    Timer {
        interval: 6000
        running: true
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0F1722"

            Image {
                id: bannerImg
                anchors.top: parent.top
                anchors.topMargin: 24
                anchors.horizontalCenter: parent.horizontalCenter
                source: "banner.png"
                fillMode: Image.PreserveAspectFit
                width: Math.min(parent.width - 48, 720)
            }

            Column {
                anchors.top: bannerImg.bottom
                anchors.topMargin: 28
                anchors.horizontalCenter: parent.horizontalCenter
                width: parent.width - 96
                spacing: 12

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Welcome to Siraj OS 1.0 (Noor)")
                    color: "#FAC05E"
                    font.pixelSize: 24
                    font.bold: true
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: qsTr("A Fedora-based KDE Plasma desktop crafted with Arabic-first typography, clean Zumurrud aesthetics, and modern developer tools.")
                    color: "#E2E8F0"
                    font.pixelSize: 15
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0F1722"

            Column {
                anchors.centerIn: parent
                width: parent.width - 96
                spacing: 14

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Zumurrud Desktop & CachyOS Performance")
                    color: "#59CD90"
                    font.pixelSize: 23
                    font.bold: true
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: qsTr("Powered by the CachyOS kernel, Darkly Plasma styling, and Papirus Emerald icons — paired with IBM Plex Sans Arabic and JetBrainsMono Nerd Font system-wide.")
                    color: "#E2E8F0"
                    font.pixelSize: 15
                }
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0F1722"

            Column {
                anchors.centerIn: parent
                width: parent.width - 96
                spacing: 14

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: qsTr("Ready for Work & Code Out of the Box")
                    color: "#3FA7D6"
                    font.pixelSize: 23
                    font.bold: true
                }

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: qsTr("Includes Waterfox as your default browser, LibreOffice with full Arabic support, and VSCodium preconfigured with Green Night Theme, Flow Icons, and Fluent Icons.")
                    color: "#E2E8F0"
                    font.pixelSize: 15
                }
            }
        }
    }
}
