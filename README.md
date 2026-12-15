# YumiUI (`main.lua`)

Biblioteca de UI para Roblox (Luau) com visual Fluent, abas em pílula, cards de status, temas e botão flutuante para abrir/fechar a janela.

## O que mudou nesta versão (1.2.0)

- **Janela com tamanho fixo 525 × 385.** Não dá pra mudar por opção; só pelo botão de redimensionar no canto inferior direito. O botão de maximizar foi removido por isso. Em telas muito pequenas a janela encolhe só o necessário pra caber.
- **Ícones do `icons.json`** usados em toda a UI (abas, cards, botões, notificações e botão flutuante), com apelidos para os nomes novos do lucide (veja a seção 8).
- **Botão de abrir/fechar aceita imagem e texto** e os dois **cobrem o botão inteiro**.
- Novo método `Window:SetFloatingButton(...)` para trocar imagem/texto depois de criar a janela.

---

## 1. Carregando a biblioteca

```lua
local Yumi = loadstring(game:HttpGet("https://raw.githubusercontent.com/os1lva7/yumi-ui/refs/heads/main/main.lua"))()
```

> Os ícones são baixados automaticamente do `icons.json`. Para desativar isso, use `getgenv().YumiNoIcons = true` **antes** de carregar.

---

## 2. Criando a janela

```lua
local Window = Yumi:CreateWindow({
    Title    = "Yumi Hub",
    Subtitle = "v1.0",
    Theme    = "OLED",                    -- Dark, OLED, Midnight, Violet, Crimson, Light
    Icon     = "rbxassetid://81991038100021", -- logo da barra de título
    MinimizeKey = Enum.KeyCode.RightControl, -- tecla que abre/fecha
})
```

A janela sempre abre em **525 × 385**. Esse tamanho é fixo e não há opção para alterá-lo. O usuário só pode redimensionar arrastando o botão do **canto inferior direito**.

### Opções do `CreateWindow`

| Opção | Tipo | Descrição |
|---|---|---|
| `Title` | string | Título da janela |
| `Subtitle` | string | Texto menor ao lado do título |
| `Theme` | string | `Dark`, `OLED`, `Midnight`, `Violet`, `Crimson`, `Light` |
| `Icon` | string/número | Logo da barra de título (e do botão flutuante, se você não definir outro) |
| `MinimizeKey` | Enum.KeyCode | Tecla para abrir/fechar. Padrão: `RightControl` |
| `FloatingButton` | bool/tabela | Botão flutuante (veja a seção 3). Padrão: aparece só no celular |
| `ShowUser` | bool | Mostra o nome do jogador no rodapé |
| `UserText` | string | Texto no lugar do nome do jogador |
| `OnSettings` | função | Executada ao clicar na engrenagem |

---

## 3. Botão de abrir e fechar (flutuante)

O botão pode ter **imagem**, **texto** ou **os dois**, e o conteúdo sempre preenche o botão por inteiro. Ele é arrastável: um toque/clique abre ou fecha a janela.

### Só imagem

```lua
local Window = Yumi:CreateWindow({
    Title = "Yumi Hub",
    FloatingButton = {
        Image = "rbxassetid://81991038100021",
    },
})
```

`Image` aceita:

- um asset: `"rbxassetid://123"` ou só o número `123`
- um nome de ícone: `"home"`, `"lucide-settings"`
- um arquivo local do executor: `"yumi/logo.png"` (usa `getcustomasset`)

### Só texto

```lua
FloatingButton = {
    Text = "Y",
}
```

O tamanho da fonte se ajusta sozinho para preencher o botão. Para fixar o tamanho, use `TextSize`.

### Imagem + texto

```lua
FloatingButton = {
    Image = "rbxassetid://81991038100021",
    Text  = "YUMI",
}
```

Com imagem, o texto fica branco com contorno para ler em qualquer fundo. Troque com `TextColor`.

### Todas as opções do botão

```lua
FloatingButton = {
    Image     = "rbxassetid://81991038100021",
    Text      = "YUMI",
    TextColor = Color3.fromRGB(255, 255, 255),
    TextSize  = 14,                         -- omita para ajuste automático
    Size      = 56,                         -- lado do botão em pixels (padrão 46)
    Corner    = 16,                         -- arredondamento (padrão 12)
    Position  = UDim2.new(0, 10, 0.5, -28), -- posição inicial
}
```

### Mostrar sempre / esconder

```lua
FloatingButton = true   -- aparece também no PC
FloatingButton = false  -- nunca aparece
```

Sem definir nada, o botão aparece só em dispositivos com toque. Se você não passar `Image` nem `Text`, ele usa a logo da janela.

### Trocar depois de criar a janela

```lua
Window:SetFloatingButton({ Image = "rbxassetid://123456", Text = "Abrir" })
Window:SetFloatingButton(false) -- remove
Window:SetFloatingButton(true)  -- volta ao padrão
```

---

## 4. Abas

```lua
local Main     = Window:AddTab({ Title = "Main",     Icon = "home" })
local Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
```

A aba chamada `Settings` é aberta ao clicar na engrenagem da barra de título.

---

## 5. Componentes

Todos os componentes com `id` ficam salvos em `Yumi.Options[id]`, então você lê o valor de qualquer lugar:

```lua
print(Yumi.Options["autofarm"].Value)
```

### Cabeçalho, seção e parágrafo

```lua
Main:AddHeader({ Title = "Farm", Subtitle = "Opções automáticas" })
Main:AddSection("Geral")
Main:AddParagraph({ Title = "Aviso", Content = "Use por sua conta e risco." })
```

### Botão

```lua
Main:AddButton({
    Title = "Teleportar",
    Description = "Vai para o spawn",
    ButtonText = "Ir",
    Callback = function()
        print("clicou")
    end,
})

-- botão de largura total
Main:AddButton({
    Full = true,
    Title = "Rejoin",
    Callback = function() print("rejoin") end,
})
```

### Toggle

```lua
local toggle = Main:AddToggle("autofarm", {
    Title = "Auto Farm",
    Description = "Farma sozinho",
    Default = false,
    Callback = function(value)
        print("Auto Farm:", value)
    end,
})

toggle:SetValue(true)
toggle:OnChanged(function(v) print("mudou", v) end)
```

### Slider

```lua
Main:AddSlider("speed", {
    Title = "Velocidade",
    Min = 16, Max = 200, Default = 50,
    Rounding = 0,
    Callback = function(value)
        local hum = game.Players.LocalPlayer.Character and game.Players.LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = value end
    end,
})
```

### Dropdown

```lua
-- seleção única
Main:AddDropdown("mode", {
    Title = "Modo",
    Values = { "Fácil", "Normal", "Difícil" },
    Default = "Normal",
    Callback = function(value) print("Modo:", value) end,
})

-- seleção múltipla
Main:AddDropdown("targets", {
    Title = "Alvos",
    Values = { "Boss", "Elite", "Mob" },
    Multi = true,
    Default = { "Boss" },
    Callback = function(selected) print(selected) end,
})
```

Com mais de 7 itens o dropdown ganha busca automática (`Searchable = true/false` para forçar).

### Input de texto

```lua
Main:AddInput("webhook", {
    Title = "Webhook",
    Placeholder = "Cole aqui...",
    Default = "",
    Callback = function(text) print("Texto:", text) end,
})

-- só números
Main:AddInput("delay", {
    Title = "Delay (s)",
    Numeric = true,
    Default = "1",
    Callback = function(n) print(n) end,
})
```

### Status cards e grade

```lua
local grid = Main:AddGrid(2, 74) -- 2 colunas, altura 74

local fps = grid:AddStatus({ Title = "FPS", Value = "60", Dot = true, DotColor = "green" })
grid:AddStatus({ Title = "Ping", Value = "32 ms", Icon = "wifi" })

fps:SetValue("144")
fps:SetDot("red")
```

---

## 6. Notificações

```lua
Window:Notify({
    Title = "Pronto!",
    Content = "Script carregado com sucesso.",
    Type = "success",  -- info, success, warning, error
    Duration = 4,
})
```

---

## 7. Controle da janela

```lua
Window:Toggle()        -- alterna
Window:Toggle(false)   -- esconde
Window:Toggle(true)    -- mostra

Window:SetTitle("Novo título")
Window:SetSubtitle("v2.0")
Window:SetTheme("Violet")
Window:SetMinimizeKey(Enum.KeyCode.K)
Window:SelectTab(Main)
Window:Destroy()       -- fecha de vez
```

---

## 8. Ícones (icons.json)

Os ícones vêm do arquivo `icons.json` do repositório e são baixados quando a biblioteca carrega:

```
https://raw.githubusercontent.com/os1lva7/yumi-ui/refs/heads/main/icons.json
```

Ele é um mapa simples `nome -> asset id`. Em qualquer opção `Icon` (abas, cards, status, botão flutuante) você pode usar:

```lua
Icon = "home"                       -- nome do JSON
Icon = "lucide-home"                -- prefixo lucide também funciona
Icon = "triangle-alert"             -- apelidos: vira "alert-triangle" do JSON
Icon = 109841253338329              -- asset id direto
Icon = "rbxassetid://109841253338329"
```

Funções úteis:

```lua
Yumi:GetIcon("home")          -- "rbxassetid://109841253338329"
Yumi:HasIcon("settings")      -- true/false
Yumi:SearchIcons("arrow", 20) -- lista de nomes
```

Para trocar a fonte dos ícones ou desativá-los:

```lua
getgenv().YumiNoIcons = true          -- antes de carregar: não baixa o JSON
Yumi.IconsUrl = "https://seu-link/icons.json" -- outra fonte (antes de CreateWindow)
Yumi:LoadIcons({ meuicone = 123456 })  -- adiciona/sobrescreve ícones
```

Se o download falhar na primeira vez, a biblioteca tenta de novo ao criar a janela.

---

## 9. Exemplo completo

```lua
local Yumi = loadstring(game:HttpGet("https://raw.githubusercontent.com/os1lva7/yumi-ui/refs/heads/main/main.lua"))()

local Window = Yumi:CreateWindow({
    Title = "Yumi Hub",
    Subtitle = "v1.0",
    Theme = "OLED",
    FloatingButton = {
        Image = "rbxassetid://81991038100021",
        Text  = "YUMI",
        Size  = 52,
    },
})

local Main     = Window:AddTab({ Title = "Main", Icon = "home" })
local Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })

Main:AddHeader({ Title = "Farm", Subtitle = "Opções automáticas" })

Main:AddToggle("autofarm", {
    Title = "Auto Farm",
    Default = false,
    Callback = function(v) print("Auto Farm:", v) end,
})

Main:AddSlider("speed", {
    Title = "Velocidade",
    Min = 16, Max = 200, Default = 50,
    Callback = function(v) print("Speed:", v) end,
})

Main:AddButton({
    Title = "Teleportar",
    ButtonText = "Ir",
    Callback = function()
        Window:Notify({ Title = "Teleport", Content = "Teleportado!", Type = "success" })
    end,
})

Settings:AddDropdown("theme", {
    Title = "Tema",
    Values = { "Dark", "OLED", "Midnight", "Violet", "Crimson", "Light" },
    Default = "OLED",
    Callback = function(name) Window:SetTheme(name) end,
})
```

---

## Dicas

- A janela abre/fecha com **RightControl** no PC e pelo **botão flutuante** no celular.
- Quer ver os nomes de ícones disponíveis? Use `Yumi:SearchIcons("")` ou abra o `icons.json` pelo link da seção 8.
- Se a imagem do botão não carregar, confira o asset id (ele precisa estar liberado pro jogo) ou use `Text` como alternativa. Sem imagem válida e sem texto, o botão mostra a primeira letra do `Title`.
- Evite repetir `id` entre componentes: o último sobrescreve o anterior em `Yumi.Options`.
