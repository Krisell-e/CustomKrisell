-- Windsacred Blessed: Cuirass
-- ID: 210000032
local s,id=GetID()
local SET_WINDSEARCHER = 0xDAF2

function s.initial_effect(c)
    -- Efecto 1: Equipar desde mano o campo
    local e1 = Effect.CreateEffect(c)
    e1:SetDescription(aux.Stringid(id, 0))
    e1:SetCategory(CATEGORY_EQUIP)
    e1:SetType(EFFECT_TYPE_IGNITION)
    e1:SetRange(LOCATION_HAND + LOCATION_MZONE)
    e1:SetProperty(EFFECT_FLAG_CARD_TARGET)
    e1:SetTarget(s.eqtg)
    e1:SetOperation(s.eqop)
    c:RegisterEffect(e1)

    -- Efecto 2: El monstruo WIND equipado es inmune a efectos de monstruos no-WIND
    local e2 = Effect.CreateEffect(c)
    e2:SetType(EFFECT_TYPE_EQUIP)
    e2:SetCode(EFFECT_IMMUNE_EFFECT)
    e2:SetValue(s.immval)
    e2:SetCondition(s.immcon)
    c:RegisterEffect(e2)

    -- Efecto 3: Quick Effect - Synchro Summon
    local e3 = Effect.CreateEffect(c)
    e3:SetDescription(aux.Stringid(id, 1))
    e3:SetCategory(CATEGORY_SPECIAL_SUMMON)
    e3:SetType(EFFECT_TYPE_QUICK_O)
    e3:SetCode(EVENT_FREE_CHAIN)
    e3:SetRange(LOCATION_SZONE)
    e3:SetCountLimit(1)
    e3:SetCondition(s.syncon)
    e3:SetTarget(s.syntg)
    e3:SetOperation(s.synop)
    c:RegisterEffect(e3)
end

-- ============================================
-- EFECTO 1: Equipar
-- ============================================
function s.eqfilter(c)
    return c:IsFaceup() and c:IsMonster() and not c:IsForbidden()
end

function s.eqtg(e, tp, eg, ep, ev, re, r, rp, chk, chkc)
    local c = e:GetHandler()
    if chkc then
        return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(tp) and s.eqfilter(chkc)
    end
    if chk == 0 then
        return Duel.GetLocationCount(tp, LOCATION_SZONE) > 0
            and Duel.IsExistingTarget(s.eqfilter, tp, LOCATION_MZONE, 0, 1, nil)
    end
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_EQUIP)
    Duel.SelectTarget(tp, s.eqfilter, tp, LOCATION_MZONE, 0, 1, 1, nil)
    Duel.SetOperationInfo(0, CATEGORY_EQUIP, c, 1, 0, 0)
end

function s.eqop(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    local tc = Duel.GetFirstTarget()
    if not c:IsRelateToEffect(e) then return end
    if not tc or not tc:IsRelateToEffect(e) or tc:IsFacedown() then return end
    if Duel.GetLocationCount(tp, LOCATION_SZONE) <= 0 then return end
    if Duel.Equip(tp, c, tc, true) then
        local e1 = Effect.CreateEffect(c)
        e1:SetType(EFFECT_TYPE_SINGLE)
        e1:SetCode(EFFECT_EQUIP_LIMIT)
        e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
        e1:SetValue(function(e, ec) return ec == e:GetLabelObject() end)
        e1:SetReset(RESET_EVENT + RESETS_STANDARD)
        e1:SetLabelObject(tc)
        c:RegisterEffect(e1)
    end
end

-- ============================================
-- EFECTO 2: Inmune a efectos de monstruos no-WIND
-- ============================================

-- Condición: el monstruo equipado debe ser de Atributo VIENTO
function s.immcon(e)
    local ec = e:GetHandler():GetEquipTarget()
    return ec and ec:IsAttribute(ATTRIBUTE_WIND)
end

-- Valor: devuelve true si el monstruo equipado es inmune al efecto 'te'
function s.immval(e, te)
    local c = e:GetHandler():GetEquipTarget()
    if not c then return false end

    -- No aplicar inmunidad contra el propio efecto (evita conflictos)
    if te:GetOwner() == e:GetHandler() then return false end

    local h = te:GetHandler()
    if not h then return false end

    -- Solo bloquear efectos cuya fuente sea un monstruo
    if not h:IsType(TYPE_MONSTER) then return false end

    -- Si la fuente es el mismo monstruo equipado, no aplicar inmunidad
    if h == c then return false end

    -- Inmune si la fuente NO es de Atributo VIENTO
    return not h:IsAttribute(ATTRIBUTE_WIND)
end

-- ============================================
-- EFECTO 3: Synchro Summon con combinaciones flexibles
-- ============================================

function s.syncon(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    local ec = c:GetEquipTarget()
    return ec and ec:IsFaceup() and ec:IsSetCard(SET_WINDSEARCHER)
end

-- Nivel real de una carta (GetLevel devuelve 0 en SZONE, usamos OriginalLevel)
function s.get_real_level(mc)
    if mc:GetLocation() == LOCATION_SZONE then
        return mc:GetOriginalLevel()
    end
    return mc:GetLevel()
end

-- Reunir equipos adicionales al monstruo equipado (excluyendo a Cuirass, que se añade aparte)
function s.get_equip_list(c, ec)
    local list = {}
    local eq = ec:GetEquipGroup()
    if eq then
        for eqc in aux.Next(eq) do
            if s.get_real_level(eqc) > 0 and eqc ~= c then
                table.insert(list, eqc)
            end
        end
    end
    table.insert(list, c) -- Cuirass siempre disponible como opción
    return list
end

-- Enumerar todas las combinaciones válidas (subconjuntos que incluyan al monstruo equipado,
-- con al menos 1 Tuner y 1 no-Tuner)
function s.build_combos(c, ec)
    local equip_list = s.get_equip_list(c, ec)
    local n = #equip_list
    local base_level = s.get_real_level(ec)
    local base_tuner = ec:IsType(TYPE_TUNER)

    local combos = {}
    local total_masks = 2 ^ n
    for mask = 0, total_masks - 1 do
        local combo = Group.CreateGroup()
        combo:AddCard(ec) -- El monstruo equipado es obligatorio
        local sum = base_level
        local has_tuner = base_tuner
        local has_non_tuner = not base_tuner
        local m = mask
        local i = 1
        while m > 0 do
            if m % 2 == 1 then
                local eqc = equip_list[i]
                combo:AddCard(eqc)
                sum = sum + s.get_real_level(eqc)
                if eqc:IsType(TYPE_TUNER) then
                    has_tuner = true
                else
                    has_non_tuner = true
                end
            end
            m = math.floor(m / 2)
            i = i + 1
        end
        if combo:GetCount() >= 2 and has_tuner and has_non_tuner then
            table.insert(combos, {combo = combo, sum = sum})
        end
    end
    return combos
end

-- Verificar si existe al menos una combinación invocable
function s.check_synchro_possible(tp, c, ec)
    local combos = s.build_combos(c, ec)
    if #combos == 0 then return false end

    local possible_levels = {}
    for _, cd in ipairs(combos) do
        possible_levels[cd.sum] = true
    end

    for sum, _ in pairs(possible_levels) do
        if Duel.IsExistingMatchingCard(function(sc)
            return sc:IsType(TYPE_SYNCHRO) and sc:GetLevel() == sum
        end, tp, LOCATION_EXTRA, 0, 1, nil) then
            return true
        end
    end
    return false
end

function s.syntg(e, tp, eg, ep, ev, re, r, rp, chk)
    if chk == 0 then
        local c = e:GetHandler()
        local ec = c:GetEquipTarget()
        if not ec or not ec:IsFaceup() then return false end
        return s.check_synchro_possible(tp, c, ec)
    end
    Duel.SetOperationInfo(0, CATEGORY_SPECIAL_SUMMON, nil, 1, tp, LOCATION_EXTRA)
end

function s.synop(e, tp, eg, ep, ev, re, r, rp)
    local c = e:GetHandler()
    local ec = c:GetEquipTarget()
    if not ec or not ec:IsFaceup() then return end

    local combos = s.build_combos(c, ec)
    if #combos == 0 then return end

    local possible_levels = {}
    for _, cd in ipairs(combos) do
        possible_levels[cd.sum] = true
    end

    -- PASO 1: Elegir el Synchro del Extra Deck
    Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_SPSUMMON)
    local sc = Duel.SelectMatchingCard(tp, function(sc)
        return sc:IsType(TYPE_SYNCHRO)
            and possible_levels[sc:GetLevel()]
            and sc:IsCanBeSpecialSummoned(e, SUMMON_TYPE_SYNCHRO, tp, false, false)
    end, tp, LOCATION_EXTRA, 0, 1, 1, nil):GetFirst()
    if not sc then return end

    -- PASO 2: Filtrar combinaciones que coincidan con el nivel del Synchro
    local target_level = sc:GetLevel()
    local matching_combos = {}
    for _, cd in ipairs(combos) do
        if cd.sum == target_level then
            table.insert(matching_combos, cd.combo)
        end
    end
    if #matching_combos == 0 then return end

    -- PASO 3: Elegir qué materiales usar
    local chosen
    if #matching_combos == 1 then
        chosen = matching_combos[1]
    else
        local possible_equips = Group.CreateGroup()
        for _, combo in ipairs(matching_combos) do
            for mc in aux.Next(combo) do
                if mc ~= ec and not possible_equips:IsContains(mc) then
                    possible_equips:AddCard(mc)
                end
            end
        end

        Duel.Hint(HINT_SELECTMSG, tp, HINTMSG_MATERIAL)
        local selected = Duel.SelectMatchingCard(tp, function(mc)
            return possible_equips:IsContains(mc)
        end, tp, LOCATION_SZONE, 0, 0, #possible_equips, nil)

        chosen = Group.CreateGroup()
        chosen:AddCard(ec)
        chosen:Merge(selected)

        local chosen_sum = 0
        for mc in aux.Next(chosen) do
            chosen_sum = chosen_sum + s.get_real_level(mc)
        end
        if chosen_sum ~= target_level then
            table.sort(matching_combos, function(a, b) return a:GetCount() < b:GetCount() end)
            chosen = matching_combos[1]
        end
    end

    -- PASO 4: Enviar materiales e invocar
    sc:SetMaterial(chosen)
    Duel.SendtoGrave(chosen, REASON_MATERIAL + REASON_SYNCHRO)
    Duel.SpecialSummon(sc, SUMMON_TYPE_SYNCHRO, tp, tp, false, false, POS_FACEUP)
    sc:CompleteProcedure()
end