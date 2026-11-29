import BSICustomizer
import QtQuick

Rectangle {
    id: card

    // Children declared inside Card { ... } land in `inner`.
    default property alias cardContent: inner.data
    property real pad: 20

    // Two height rules, and they must not feed each other:
    //  * a page that sets Layout.preferredHeight / Layout.fillHeight wins, and
    //    `inner` hands that height to children that use anchors.fill: parent
    //    (the pattern every page uses) - without it those children collapsed to
    //    zero height and the card rendered as an empty box;
    //  * otherwise the card wraps its content, measured from the children's
    //    implicitHeight.  childrenRect is deliberately NOT used here: it would
    //    depend on inner.height, which depends on card.height, which depends on
    //    implicitHeight - a binding loop.
    implicitHeight: {
        let h = 0;
        for (let i = 0; i < inner.children.length; ++i) {
            const c = inner.children[i].implicitHeight;
            // non-visual children (Timer, Connections, ...) have no implicit
            // size; feeding undefined to Math.max would poison it with NaN
            if (c > 0)
                h = Math.max(h, c);
        }
        return h + pad * 2;
    }
    implicitWidth: {
        let w = 0;
        for (let i = 0; i < inner.children.length; ++i) {
            const c = inner.children[i].implicitWidth;
            if (c > 0)
                w = Math.max(w, c);
        }
        return w + pad * 2;
    }

    color: "transparent"
    radius: 20
    border.width: 0

    // Deep skeuomorphic drop shadow beneath the raised panel.
    Rectangle {
        x: 2; y: 6
        width: parent.width - 4
        height: parent.height
        radius: card.radius
        color: Qt.rgba(0, 0, 0, Theme.dark ? 0.55 : 0.18)
        z: -2
    }
    Rectangle {
        x: 1; y: 3
        width: parent.width - 2
        height: parent.height
        radius: card.radius
        color: Theme.dropShadow
        z: -1
    }

    // Frosted translucent glass body with brushed vertical depth.
    Rectangle {
        anchors.fill: parent
        radius: card.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.glassRaised }
            GradientStop { position: 1.0; color: Theme.glassSurface }
        }
        border.width: 1
        border.color: Theme.border
        clip: true

        // Subtle glass sheen across the upper bevel.
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            height: Math.min(84, parent.height * 0.52)
            gradient: Gradient {
                GradientStop { position: 0.0; color: Theme.glassSheen }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
        // Soft liquid reflection that brightens on hover without repainting
        // or blurring the whole page behind every card.
        Rectangle {
            width: Math.max(48, parent.width * 0.34)
            height: Math.max(70, parent.height * 1.7)
            x: parent.width * 0.22
            y: -parent.height * 0.34
            rotation: -22
            opacity: glassHover.hovered ? 0.22 : 0.10
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.glassHighlight }
                GradientStop { position: 1.0; color: "transparent" }
            }
            Behavior on opacity { NumberAnimation { duration: Theme.motionDuration } }
        }
        // Crisp skeuomorphic top specular edge highlight.
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            anchors.leftMargin: card.radius * 0.55; anchors.rightMargin: card.radius * 0.55
            anchors.topMargin: 1
            height: 1
            color: Theme.glassEdgeTop
        }
        // Subtle bottom inner rim shadow.
        Rectangle {
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.leftMargin: card.radius * 0.55; anchors.rightMargin: card.radius * 0.55
            anchors.bottomMargin: 1
            height: 1
            color: Theme.glassEdgeBottom
        }
    }

    Item {
        id: inner
        x: card.pad
        y: card.pad
        width: Math.max(0, card.width - card.pad * 2)
        height: Math.max(0, card.height - card.pad * 2)
    }

    HoverHandler { id: glassHover }
}
