--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Source"):WaitForChild("Shared")
local Text = require(Shared.Config.Text) :: any
local UI = script.Parent.Parent
local Glyph = require(UI.Glyph)
local Make = require(UI.Make)
local Theme = require(UI.Theme)
local Button = require(script.Parent.Button)
local Surface = require(script.Parent.Surface)

local Modal = {}
Modal.__index = Modal

export type Props = {
	Title: string,
	Body: string?,
	Glyph: string?,
	ConfirmText: string?,
	CancelText: string?,
	Danger: boolean?,
	OnConfirm: (() -> ())?,
	OnCancel: (() -> ())?,
	Parent: Instance?,
}

local COMPONENT = Theme.Component
local FILL = "Paper"

function Modal.new(props: Props)
	local surface = Surface.new({ Width = COMPONENT.ModalWidth, Name = "Modal" })
	local card = surface.Card
	Make.padding(card, Theme.Space.XL)
	Make.list(card, "V", Theme.Space.L)

	local header = Make.frame({ Name = "Header", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 1 }, card)
	Make.list(header, "H", Theme.Space.M)
	if props.Glyph then
		local glyph = Glyph.new(props.Glyph, COMPONENT.GlyphSize.Large, Theme.text("Ink", FILL))
		glyph.LayoutOrder = 1
		glyph.Parent = header
	end
	Make.label(props.Title, { Size = "Headline", Font = "Display", Text = "Ink", On = FILL }, { LayoutOrder = 2 }, header)

	if props.Body then
		Make.label(props.Body, { Size = "Body", Font = "Body", Text = "InkSoft", On = FILL }, {
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.fromScale(1, 0),
			TextWrapped = true,
			LayoutOrder = 2,
		}, card)
	end

	local footer = Make.frame({ Name = "Footer", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 3 }, card)
	Make.list(footer, "H", Theme.Space.M, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
	Make.padding(footer, 0, Theme.Space.S, 0, 0)

	local cancel = Button.new({
		Text = props.CancelText or Text.Common.Cancel,
		Variant = "ghost",
		Sound = "close",
		Parent = footer,
		LayoutOrder = 1,
		Name = "Cancel",
	})
	local confirm = Button.new({
		Text = props.ConfirmText or Text.Common.Confirm,
		Variant = if props.Danger then "danger" else "primary",
		HoldSeconds = if props.Danger then COMPONENT.HoldSeconds else nil,
		Sound = "success",
		Parent = footer,
		LayoutOrder = 2,
		Name = "Confirm",
	})

	local self = setmetatable({
		Instance = surface.Instance,
		Surface = surface,
		Cancel = cancel,
		Confirm = confirm,
		_onConfirm = props.OnConfirm,
		_onCancel = props.OnCancel,
		_closed = false,
		Closed = nil :: (() -> ())?,
	}, Modal)
	cancel:onActivated(function()
		self:cancel()
	end)
	confirm:onActivated(function()
		self:confirm()
	end)
	surface.Instance.Parent = props.Parent
	return self
end

export type Modal = typeof(Modal.new({ Title = "" }))

function Modal._finish(self: Modal, handler: (() -> ())?)
	if self._closed then
		return
	end
	self._closed = true
	if handler then
		task.spawn(handler)
	end
	if self.Closed then
		self.Closed()
	end
end

function Modal.confirm(self: Modal)
	self:_finish(self._onConfirm)
end

function Modal.cancel(self: Modal)
	self:_finish(self._onCancel)
end

function Modal.Destroy(self: Modal)
	self.Cancel:Destroy()
	self.Confirm:Destroy()
	self.Surface:Destroy()
end

return Modal
